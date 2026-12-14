# frozen_string_literal: true

require "date"
require "set"
require_relative "bibliography_validator"
require_relative "citation_validator"
require_relative "entity_validator"
require_relative "front_matter_validator"
require_relative "protocol_permalink"
require_relative "reverse_index"
require_relative "result"
require_relative "ui_translations_validator"

module ErasSite
  LoadedRecord = Struct.new(:schema, :data, :path, :id, keyword_init: true)

  class RepositoryValidator
    TIMEZONE_ENV_MUTEX = Mutex.new
    PUBLIC_DEPENDENCY_FIELDS = {
      "resources" => {
        "author_id" => "contributors",
        "institution_id" => "institutions"
      }.freeze,
      "guidelines" => {
        "author_id" => "contributors",
        "resource_id" => "resources"
      }.freeze,
      "meetings" => {
        "contributor_id" => "contributors",
        "resource_id" => "resources"
      }.freeze,
      "contributors" => {
        "institution_id" => "institutions"
      }.freeze,
      "leader_history" => {
        "leader_id" => "contributors"
      }.freeze,
      "protocols" => {
        "institution_id" => "institutions",
        "surgery_champion_id" => "contributors",
        "anesthesiology_champion_id" => "contributors",
        "resource_id" => "resources"
      }.freeze,
      "protocol_process_measures" => {
        "protocol_id" => "protocols",
        "process_measure_id" => "process_measures",
        "protocol_process_measure_logic_id" => "protocol_process_measures_logic"
      }.freeze
    }.freeze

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
      CitationValidator.new(bibliography: bibliography, collector: collector).validate(pages)
      validate_entity_pages(pages, records)

      ui_translations = if @validate_ui_translations
                          UiTranslationsValidator.new(source: source, locales: locales, collector: collector).validate
                        else
                          {}.freeze
                        end

      collector.raise_if_any!

      approved = build_approved_indexes(records)
      published, withheld = build_published_indexes(records, approved)
      validate_current_leader_images(records, published)
      collector.raise_if_any!

      relationships = ContributorReverseIndex.new(published, build_date: build_date).build
      FoundationResult.new(
        approved_indexes: approved,
        published_indexes: published,
        withheld_approved_records: withheld,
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
          children = Dir.children(directory).sort
          if children.include?(".gitkeep")
            sentinel = File.join(directory, ".gitkeep")
            unless children == [".gitkeep"] && File.file?(sentinel) && !File.symlink?(sentinel)
              collector.add(relative_path(sentinel), ".gitkeep is allowed only as the sole regular non-symlink entry in an empty canonical directory")
            end
          end

          children.each do |filename|
            # Git cannot retain an empty directory. The exact sentinel is
            # handled above and never treated as an entity record.
            next if filename == ".gitkeep"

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
      BibliographyValidator.new(source: source, collector: collector).validate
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
          public_dependencies(loaded).each do |dependency|
            validate_fk(
              loaded,
              dependency.fetch(:field),
              dependency.fetch(:target_id),
              dependency.fetch(:target_type),
              records
            )
          end
        end
      end

      each_record(records, "guidelines") do |loaded|
        validate_citekeys(loaded, "publication_id", loaded.data["publication_id"], bibliography)
      end
      each_record(records, "publications") do |loaded|
        validate_citekeys(loaded, "publication_id", loaded.data["publication_id"], bibliography)
        validate_publication_bibliography_metadata(loaded, bibliography[loaded.id])
      end
      each_record(records, "protocols") do |loaded|
        validate_citekeys(loaded, "publication_id", loaded.data["publication_id"], bibliography)
      end
    end

    def validate_fk(source_record, field, values, target_type, records)
      Array(values).compact.each do |value|
        next unless value.is_a?(Integer) && value.positive?
        target = records.fetch(target_type).fetch(value.to_s, nil)
        collector.add(source_record.path, "#{field} references missing #{target_type} ID #{value}") unless target
      end
    end

    def public_dependencies(loaded)
      dependencies = []
      fields = PUBLIC_DEPENDENCY_FIELDS.fetch(loaded.schema.key, {})
      fields.each do |field, target_type|
        append_dependencies(dependencies, field, loaded.data[field], target_type)
      end

      if loaded.schema.key == "meeting_sessions"
        append_dependencies(dependencies, "meeting_id", loaded.data["meeting_id"], "meetings")
        Array(loaded.data["sessions"]).each_with_index do |session, index|
          next unless session.is_a?(Hash)

          contributors = Array(session["contributors"]).filter_map do |relationship|
            relationship["contributor_id"] if relationship.is_a?(Hash)
          end
          append_dependencies(
            dependencies,
            "sessions[#{index}].contributors",
            contributors,
            "contributors"
          )
          append_dependencies(
            dependencies,
            "sessions[#{index}].resource_id",
            session["resource_id"],
            "resources"
          )
        end
      end

      dependencies
    end

    def append_dependencies(output, field, values, target_type)
      Array(values).compact.each do |target_id|
        next unless target_id.is_a?(Integer) && target_id.positive?

        output << {
          field: field,
          target_type: target_type,
          target_id: target_id
        }
      end
    end

    def validate_citekeys(loaded, field, values, bibliography)
      Array(values).compact.each do |citekey|
        next unless citekey.is_a?(String)
        collector.add(loaded.path, "#{field} citekey `#{citekey}` does not resolve exactly once in references.bib") unless bibliography.key?(citekey)
      end
    end

    def validate_publication_bibliography_metadata(loaded, entry)
      return unless entry

      {
        "title" => [:text, true],
        "year" => [:integer, true],
        "journal" => [:text, true],
        "doi" => [:doi, false],
        "pmid" => [:text, false]
      }.each do |field, (type, required)|
        next if !required && loaded.data[field].nil?

        yaml_value = normalize_publication_metadata(loaded.data[field], type)
        bibtex_value = normalize_publication_metadata(bibtex_value(entry, field), type)
        next if yaml_value == bibtex_value

        collector.add(
          loaded.path,
          "publication #{field} #{loaded.data[field].inspect} must match BibTeX #{field} #{bibtex_value(entry, field).inspect}"
        )
      end
    end

    def bibtex_value(entry, field)
      value = entry[field.to_sym]
      return nil if value.nil?

      copy = value.dup
      strings = entry.bibliography ? entry.bibliography.strings.values : []
      copy.replace(*strings).join.convert(:latex).to_s
    rescue StandardError
      value.to_s
    end

    def normalize_publication_metadata(value, type)
      return nil if value.nil? || (value.respond_to?(:empty?) && value.empty?)

      case type
      when :integer
        Integer(value.to_s, 10)
      when :doi
        normalize_bibtex_text(value).downcase
      else
        normalize_bibtex_text(value)
      end
    rescue ArgumentError
      value.to_s
    end

    def normalize_bibtex_text(value)
      value.to_s.tr("~", " ").gsub(/\s+/, " ").strip
    end

    def validate_current_leader_images(records, published)
      each_record(records, "leader_history") do |loaded|
        next unless published.fetch("leader_history").key?(loaded.id)
        starts = parse_date(loaded.data["term_start"])
        ending = parse_date(loaded.data["term_end"])
        next unless starts && starts <= build_date && (!ending || ending >= build_date)
        contributor = records.fetch("contributors")[loaded.data["leader_id"].to_s]
        next unless contributor && published.fetch("contributors").key?(contributor.id)
        image_path = contributor.data["profile_image_path"]
        unless image_path.is_a?(String) && !image_path.strip.empty?
          collector.add(contributor.path, "approved current leader requires profile_image_path")
          next
        end

        absolute = File.expand_path(image_path, source)
        next unless absolute.start_with?(source + File::SEPARATOR)
        next unless File.file?(absolute) && !File.symlink?(absolute)

        info = ImageInspector.inspect(absolute)
        next unless info.bitmap? && info.width && info.height

        unless info.width * 3 == info.height * 4
          collector.add(contributor.path, "approved current-leader portrait must have an exact 4:3 aspect ratio")
        end
        if info.width < 960 || info.height < 720
          collector.add(contributor.path, "approved current-leader portrait must be at least 960x720 pixels")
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
          unless localized.is_a?(String) && !localized.strip.empty?
            collector.add(page.relative_path, "meeting page requires a complete canonical `#{page.locale}` translation")
            next
          end
          if page.data["title"] != localized
            collector.add(page.relative_path, "meeting page title conflicts with its canonical localized meeting title")
          end
        end
      end
    end

    def validate_protocol_page_title(page, protocol, records)
      institution_ids = Array(protocol.data["institution_id"])
      institutions = institution_ids.filter_map do |id|
        records.fetch("institutions").fetch(id.to_s, nil)
      end
      validate_protocol_page_permalink(page, protocol, institution_ids, institutions)

      name = protocol.data.dig("translations", page.locale, "protocol_name")
      unless name.is_a?(String) && !name.strip.empty?
        collector.add(page.relative_path, "protocol page requires a complete canonical `#{page.locale}` translation")
        return
      end

      institution_names = institutions.filter_map { |institution| institution.data["name"] }
      expected = "#{name} ERAS Protocol"
      if institution_names.length >= 3
        expected += " (Multicenter)"
      elsif !institution_names.empty?
        expected += " (#{institution_names.join('; ')})"
      end
      if page.data["title"] != expected
        collector.add(page.relative_path, "protocol page title must be `#{expected}`")
      end

      concise_names = institutions.filter_map do |institution|
        short_name = institution.data.dig("translations", page.locale, "short_name")
        short_name = nil unless short_name.is_a?(String) && !short_name.strip.empty?
        short_name || institution.data["name"]
      end
      expected_breadcrumb = "#{name} ERAS Protocol"
      if concise_names.length >= 3
        expected_breadcrumb += " (Multicenter)"
      elsif !concise_names.empty?
        expected_breadcrumb += " (#{concise_names.join('; ')})"
      end
      final_breadcrumb = Array(page.data["breadcrumbs"]).last
      if !final_breadcrumb.is_a?(Hash) || final_breadcrumb["title"] != expected_breadcrumb
        collector.add(page.relative_path, "protocol final breadcrumb title must be `#{expected_breadcrumb}`")
      end
    end

    def validate_protocol_page_permalink(page, protocol, institution_ids, institutions)
      return if institution_ids.empty? || institutions.length != institution_ids.length

      institution_names = institutions.map do |institution|
        short_name = institution.data.dig("translations", "en", "short_name")
        short_name = nil unless short_name.is_a?(String) && !short_name.strip.empty?
        short_name || institution.data["name"]
      end
      expected = ProtocolPermalink.build(
        institution_names: institution_names,
        specialty: protocol.data.dig("translations", "en", "protocol_specialty"),
        protocol_name: protocol.data.dig("translations", "en", "protocol_name")
      )
      unless expected
        collector.add(
          page.relative_path,
          "protocol permalink requires canonical English institution names, protocol_specialty, and protocol_name"
        )
        return
      end

      return if page.data["permalink"] == expected

      collector.add(page.relative_path, "protocol permalink must be `#{expected}`")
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

    def build_published_indexes(records, approved)
      eligible = Schema::ENTITIES.each_with_object({}) do |schema, output|
        output[schema.key] = records.fetch(schema.key).select do |_id, loaded|
          approved_record?(loaded)
        end
      end
      withheld = Schema::ENTITIES.each_with_object({}) { |schema, output| output[schema.key] = {} }

      loop do
        removals = []
        Schema::ENTITIES.each do |schema|
          eligible.fetch(schema.key).each do |id, loaded|
            blockers = public_dependencies(loaded).filter_map do |dependency|
              target_type = dependency.fetch(:target_type)
              target_id = dependency.fetch(:target_id).to_s
              next if eligible.fetch(target_type).key?(target_id)

              target = records.fetch(target_type).fetch(target_id)
              {
                "field" => dependency.fetch(:field),
                "target_type" => target_type,
                "target_id" => dependency.fetch(:target_id),
                "reason" => approved_record?(target) ? "dependency_withheld" : "not_approved"
              }
            end
            removals << [schema.key, id, loaded, blockers] unless blockers.empty?
          end
        end
        break if removals.empty?

        removals.each do |entity_type, id, loaded, blockers|
          eligible.fetch(entity_type).delete(id)
          withheld.fetch(entity_type)[id] = {
            "path" => loaded.path,
            "dependencies" => blockers
          }
        end
      end

      published = Schema::ENTITIES.each_with_object({}) do |schema, output|
        output[schema.key] = eligible.fetch(schema.key).each_key.each_with_object({}) do |id, typed|
          typed[id] = approved.fetch(schema.key).fetch(id)
        end.freeze
      end.freeze
      ordered_withheld = Schema::ENTITIES.each_with_object({}) do |schema, output|
        typed = withheld.fetch(schema.key)
        output[schema.key] = typed.keys
                                       .sort_by { |key| numeric_key?(key) ? [0, key.to_i, key] : [1, 0, key] }
                                       .each_with_object({}) { |id, ordered| ordered[id] = typed.fetch(id) }
      end

      [published, deep_copy_and_freeze(ordered_withheld)]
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
