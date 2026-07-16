# frozen_string_literal: true

require "date"
require "set"
require_relative "entity_validator"
require_relative "front_matter_validator"
require_relative "reverse_index"
require_relative "result"
require_relative "ui_translations_validator"

module ErasSite
  LoadedRecord = Struct.new(:schema, :data, :path, :id, keyword_init: true)

  class RepositoryValidator
    TIMEZONE_ENV_MUTEX = Mutex.new

    attr_reader :source, :config, :collector, :locales, :timezone_name, :build_date

    def initialize(source:, config: {}, build_time: nil, validate_pages: true, validate_ui_translations: true)
      @source = File.expand_path(source)
      @config = config || {}
      @collector = IssueCollector.new
      @locales = configured_locales
      @timezone_name = config.fetch("timezone", "America/Denver").to_s
      @build_date = resolve_build_date(build_time)
      @validate_pages = validate_pages
      @validate_ui_translations = validate_ui_translations
    end

    def validate!
      records = load_entities
      bibliography = validate_bibliography
      validate_global_uniqueness(records)
      validate_relationships(records, bibliography)

      pages = if @validate_pages
                FrontMatterValidator.new(
                  source: source,
                  locales: locales,
                  collector: collector,
                  layout_allowlist: foundation_config["layouts"]
                ).validate
              else
                []
              end
      validate_entity_pages(pages, records)

      ui_translations = if @validate_ui_translations
                          UiTranslationsValidator.new(source: source, locales: locales, collector: collector).validate
                        else
                          {}.freeze
                        end

      collector.raise_if_any!

      approved = build_approved_indexes(records)
      relationships = ContributorReverseIndex.new(approved, build_date: build_date).build
      FoundationResult.new(
        approved_indexes: approved,
        contributor_relationships: relationships,
        pages: pages,
        ui_translations: ui_translations,
        bibliography_citekeys: bibliography.keys.sort,
        build_date: build_date
      )
    end

    private

    def configured_locales
      values = config["languages"] || config["locales"] || [config["default_lang"] || "en"]
      locales = Array(values).map(&:to_s)
      locales = ["en"] if locales.empty?
      locales.uniq
    end

    def foundation_config
      value = config["eras_foundation"]
      value.is_a?(Hash) ? value : {}
    end

    def resolve_build_date(build_time)
      return build_time if build_time.is_a?(Date) && !build_time.is_a?(DateTime)

      instant = build_time || Time.now
      begin
        require "tzinfo"
      rescue LoadError
        return system_timezone_date(instant)
      end

      timezone = TZInfo::Timezone.get(timezone_name)
      time = instant.respond_to?(:to_time) ? instant.to_time : instant
      timezone.utc_to_local(time.getutc).to_date
    rescue TZInfo::InvalidTimezoneIdentifier
      collector.add("_config.yml", "timezone `#{timezone_name}` does not resolve to a known IANA timezone")
      instant.respond_to?(:to_date) ? instant.to_date : Date.today
    end

    def system_timezone_date(instant)
      unless system_timezone?(timezone_name)
        collector.add("_config.yml", "timezone `#{timezone_name}` does not resolve to a known IANA timezone")
        return instant.respond_to?(:to_date) ? instant.to_date : Date.today
      end

      time = instant.respond_to?(:to_time) ? instant.to_time : instant
      TIMEZONE_ENV_MUTEX.synchronize do
        previous_exists = ENV.key?("TZ")
        previous_value = ENV["TZ"]
        begin
          ENV["TZ"] = timezone_name
          Time.at(time.to_f).localtime.to_date
        ensure
          previous_exists ? ENV["TZ"] = previous_value : ENV.delete("TZ")
        end
      end
    end

    def system_timezone?(value)
      segments = value.split("/")
      return false if segments.any? { |segment| segment.empty? || segment == "." || segment == ".." }

      EntityValidator::ZONEINFO_ROOTS.any? do |root|
        candidate = File.expand_path(value, root)
        candidate.start_with?(root + File::SEPARATOR) && File.file?(candidate)
      end
    end

    def load_entities
      validator = EntityValidator.new(source: source, locales: locales, collector: collector)
      Schema::ENTITIES.each_with_object({}) do |schema, all|
        records = {}
        directory = File.join(source, schema.directory)
        if File.exist?(directory) && (!File.directory?(directory) || File.symlink?(directory))
          collector.add(schema.directory, "canonical entity path must be a real directory, not a file or symlink")
          all[schema.key] = records
          next
        end

        if File.directory?(directory)
          Dir.children(directory).sort.each do |filename|
            # Git cannot retain an empty directory. The one exact sentinel is
            # ignored so a clean clone can preserve canonical directory shape;
            # every other non-entity entry remains an error.
            next if filename == ".gitkeep" && File.file?(File.join(directory, filename)) && !File.symlink?(File.join(directory, filename))

            path = File.join(directory, filename)
            relative = relative_path(path)
            match = schema.filename_pattern.match(filename)
            unless match && File.file?(path) && !File.symlink?(path)
              collector.add(relative, "unsupported canonical-directory entry or filename")
              next
            end

            data = RawYaml.load_file(path, expected_root: :mapping, collector: collector)
            next unless data.is_a?(Hash)

            filename_id = match[1]
            validator.validate_with_approval(schema, data, path: relative, filename_id: filename_id)
            id = normalized_id(schema, data[schema.id_key])
            next unless id
            if records.key?(id)
              collector.add(relative, "duplicate or reused #{schema.id_key} `#{id}`")
              next
            end
            records[id] = LoadedRecord.new(schema: schema, data: data, path: relative, id: id)
          end
        end
        all[schema.key] = sort_loaded_records(records)
      end
    end

    def normalized_id(schema, value)
      if schema.key == "publications"
        value if value.is_a?(String) && !value.empty?
      elsif value.is_a?(Integer) && value.positive?
        value.to_s
      end
    end

    def sort_loaded_records(records)
      records.keys.sort_by { |key| numeric_key?(key) ? [0, key.to_i, key] : [1, 0, key] }
             .each_with_object({}) { |key, memo| memo[key] = records[key] }
    end

    def validate_bibliography
      path = File.join(source, "_references", "references.bib")
      unless File.file?(path) && !File.symlink?(path)
        collector.add("_references/references.bib", "canonical bibliography is missing")
        return {}
      end
      bytes = File.binread(path)
      text = RawYaml.validate_encoding_and_lines(bytes, "_references/references.bib", collector)
      return {} unless text

      entries = {}
      text.scan(/^\s*@([A-Za-z]+)\s*[\{(]\s*([^,\s]+)\s*,/) do |entry_type, citekey|
        next if %w[comment preamble string].include?(entry_type.downcase)
        unless citekey.match?(/\A[A-Za-z0-9][A-Za-z0-9_.:+\/-]*\z/)
          collector.add("_references/references.bib", "malformed BibTeX citekey `#{citekey}`")
          next
        end
        if entries.key?(citekey)
          collector.add("_references/references.bib", "duplicate BibTeX citekey `#{citekey}`")
        else
          entries[citekey] = true
        end
      end
      entries
    end

    def validate_global_uniqueness(records)
      validate_unique_scalar(records.fetch("publications"), "doi", case_insensitive: true)
      validate_unique_scalar(records.fetch("publications"), "pmid")

      session_ids = {}
      records.fetch("meeting_sessions").each_value do |agenda|
        Array(agenda.data["sessions"]).each do |session|
          next unless session.is_a?(Hash) && session["session_id"].is_a?(String)
          id = session["session_id"]
          if session_ids.key?(id)
            collector.add(agenda.path, "session_id `#{id}` is globally duplicated with #{session_ids[id]}")
          else
            session_ids[id] = agenda.path
          end
        end
      end
    end

    def validate_unique_scalar(loaded_records, field, case_insensitive: false)
      seen = {}
      loaded_records.each_value do |loaded|
        value = loaded.data[field]
        next if value.nil?
        key = case_insensitive && value.is_a?(String) ? value.downcase : value
        if seen.key?(key)
          collector.add(loaded.path, "#{field} `#{value}` duplicates #{seen[key]}")
        else
          seen[key] = loaded.path
        end
      end
    end

    def validate_relationships(records, bibliography)
      records.each_value do |typed_records|
        typed_records.each_value do |loaded|
          reviewer = loaded.data["reviewer_id"]
          validate_fk(loaded, "reviewer_id", reviewer, "contributors", records) unless reviewer.nil?
        end
      end

      each_record(records, "resources") do |loaded|
        validate_fk(loaded, "author_id", loaded.data["author_id"], "contributors", records)
        validate_fk(loaded, "institution_id", loaded.data["institution_id"], "institutions", records)
      end
      each_record(records, "guidelines") do |loaded|
        validate_fk(loaded, "author_id", loaded.data["author_id"], "contributors", records)
        validate_fk(loaded, "resource_id", loaded.data["resource_id"], "resources", records)
        validate_citekeys(loaded, "publication_id", loaded.data["publication_id"], bibliography)
      end
      each_record(records, "meetings") do |loaded|
        validate_fk(loaded, "contributor_id", loaded.data["contributor_id"], "contributors", records)
        validate_fk(loaded, "resource_id", loaded.data["resource_id"], "resources", records)
      end
      each_record(records, "meeting_sessions") do |loaded|
        validate_fk(loaded, "meeting_id", loaded.data["meeting_id"], "meetings", records)
        Array(loaded.data["sessions"]).each_with_index do |session, index|
          next unless session.is_a?(Hash)
          contributors = Array(session["contributors"]).filter_map do |relationship|
            relationship["contributor_id"] if relationship.is_a?(Hash)
          end
          validate_fk(loaded, "sessions[#{index}].contributors", contributors, "contributors", records)
          validate_fk(loaded, "sessions[#{index}].resource_id", session["resource_id"], "resources", records)
        end
      end
      each_record(records, "publications") do |loaded|
        validate_citekeys(loaded, "publication_id", loaded.data["publication_id"], bibliography)
      end
      each_record(records, "contributors") do |loaded|
        validate_fk(loaded, "institution_id", loaded.data["institution_id"], "institutions", records)
      end
      each_record(records, "leader_history") do |loaded|
        validate_fk(loaded, "leader_id", loaded.data["leader_id"], "contributors", records)
      end
      each_record(records, "protocols") do |loaded|
        validate_fk(loaded, "institution_id", loaded.data["institution_id"], "institutions", records)
        validate_fk(loaded, "surgery_champion_id", loaded.data["surgery_champion_id"], "contributors", records)
        validate_fk(loaded, "anesthesiology_champion_id", loaded.data["anesthesiology_champion_id"], "contributors", records)
        validate_fk(loaded, "resource_id", loaded.data["resource_id"], "resources", records)
        validate_citekeys(loaded, "publication_id", loaded.data["publication_id"], bibliography)
      end
      each_record(records, "protocol_process_measures") do |loaded|
        validate_fk(loaded, "protocol_id", loaded.data["protocol_id"], "protocols", records)
        validate_fk(loaded, "process_measure_id", loaded.data["process_measure_id"], "process_measures", records)
        validate_fk(loaded, "protocol_process_measure_logic_id", loaded.data["protocol_process_measure_logic_id"], "protocol_process_measures_logic", records)
      end

      validate_current_leader_images(records)
    end

    def validate_fk(source_record, field, values, target_type, records)
      Array(values).compact.each do |value|
        next unless value.is_a?(Integer) && value.positive?
        target = records.fetch(target_type).fetch(value.to_s, nil)
        unless target
          collector.add(source_record.path, "#{field} references missing #{target_type} ID #{value}")
          next
        end
        if approved_record?(source_record) && !approved_record?(target)
          collector.add(source_record.path, "approved #{source_record.schema.key} record depends on unapproved #{target_type} ID #{value}")
        end
      end
    end

    def validate_citekeys(loaded, field, values, bibliography)
      Array(values).compact.each do |citekey|
        next unless citekey.is_a?(String)
        collector.add(loaded.path, "#{field} citekey `#{citekey}` does not resolve exactly once in references.bib") unless bibliography.key?(citekey)
      end
    end

    def validate_current_leader_images(records)
      each_record(records, "leader_history") do |loaded|
        next unless approved_record?(loaded)
        starts = parse_date(loaded.data["term_start"])
        ending = parse_date(loaded.data["term_end"])
        next unless starts && starts <= build_date && (!ending || ending >= build_date)
        contributor = records.fetch("contributors")[loaded.data["leader_id"].to_s]
        next unless contributor && approved_record?(contributor)
        unless contributor.data["profile_image_path"].is_a?(String) && !contributor.data["profile_image_path"].strip.empty?
          collector.add(contributor.path, "approved current leader requires profile_image_path")
        end
      end
    end

    def validate_entity_pages(pages, records)
      pages.each do |page|
        data = page.data
        if data["protocol_id"].is_a?(Integer)
          loaded = records.fetch("protocols")[data["protocol_id"].to_s]
          unless loaded
            collector.add(page.relative_path, "protocol_id does not resolve to one canonical protocol")
            next
          end
          validate_protocol_page_title(page, loaded, records)
        elsif data["meeting_id"].is_a?(Integer)
          loaded = records.fetch("meetings")[data["meeting_id"].to_s]
          unless loaded
            collector.add(page.relative_path, "meeting_id does not resolve to one canonical meeting")
            next
          end
          localized = loaded.data.dig("translations", page.locale, "title")
          if localized.is_a?(String) && page.data["title"] != localized
            collector.add(page.relative_path, "meeting page title conflicts with its canonical localized meeting title")
          end
        end
      end
    end

    def validate_protocol_page_title(page, protocol, records)
      name = protocol.data.dig("translations", page.locale, "protocol_name")
      return unless name.is_a?(String)
      institution_names = Array(protocol.data["institution_id"]).filter_map do |id|
        records.fetch("institutions").fetch(id.to_s, nil)&.data&.fetch("name", nil)
      end
      expected = "#{name} ERAS Protocol"
      expected += " (#{institution_names.join('; ')})" unless institution_names.empty?
      if page.data["title"] != expected
        collector.add(page.relative_path, "protocol page title must be `#{expected}`")
      end
    end

    def build_approved_indexes(records)
      Schema::ENTITIES.each_with_object({}) do |schema, output|
        typed = records.fetch(schema.key)
        approved = typed.select { |_id, loaded| approved_record?(loaded) }
        output[schema.key] = approved.each_with_object({}) do |(id, loaded), memo|
          memo[id] = deep_copy_and_freeze(loaded.data)
        end.freeze
      end.freeze
    end

    def each_record(records, type, &block)
      records.fetch(type).each_value(&block)
    end

    def approved_record?(loaded)
      loaded.data["approved"] == "APPROVED"
    end

    def parse_date(value)
      Date.iso8601(value) if value.is_a?(String)
    rescue Date::Error
      nil
    end

    def numeric_key?(value)
      value.match?(/\A[1-9][0-9]*\z/)
    end

    def deep_copy_and_freeze(value)
      copy = case value
             when Hash
               value.each_with_object({}) { |(key, item), memo| memo[key.dup.freeze] = deep_copy_and_freeze(item) }
             when Array
               value.map { |item| deep_copy_and_freeze(item) }
             when String
               value.dup
             else
               value
             end
      copy.freeze
    end

    def relative_path(path)
      path.delete_prefix(source + File::SEPARATOR)
    end
  end
end
