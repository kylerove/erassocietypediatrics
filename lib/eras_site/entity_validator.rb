# frozen_string_literal: true

require "date"
require "uri"
require_relative "image_inspector"
require_relative "schema"

module ErasSite
  class EntityValidator
    SESSION_KEYS = %w[
      session_id session_type date start_time end_time track location contributors
      resource_id translations
    ].freeze
    SESSION_REQUIRED_KEYS = %w[session_id session_type date translations].freeze
    SESSION_CONTRIBUTOR_KEYS = %w[contributor_id role].freeze
    APPROVED_REQUIRED_TRANSLATIONS = {
      "resources" => %w[title],
      "guidelines" => %w[title description],
      "meetings" => %w[title],
      "publications" => %w[population_and_design pediatric_eras_relevance why_selected limitations],
      "protocols" => %w[protocol_name description barriers_continued_challenges solutions_implemented],
      "process_measures" => %w[process_measure_label process_measure_description],
      "protocol_process_measures_logic" => %w[protocol_process_measure_logic_description]
    }.freeze
    ZONEINFO_ROOTS = %w[
      /usr/share/zoneinfo
      /usr/share/lib/zoneinfo
      /usr/lib/zoneinfo
    ].freeze

    attr_reader :source, :locales, :collector

    def initialize(source:, locales:, collector:)
      @source = File.expand_path(source)
      @locales = locales.map(&:to_s).freeze
      @collector = collector
    end

    def validate(schema, record, path:, filename_id:)
      return unless record.is_a?(Hash)

      validate_root_keys(schema, record, path)
      validate_identity(schema, record, filename_id, path)
      validate_approval(record, path)
      validate_entity_fields(schema.key, record, path)
      validate_translations(schema.key, record["translations"], schema.translation_fields, path) if schema.translation_fields
    end

    private

    def validate_root_keys(schema, record, path)
      non_string_keys = record.keys.reject { |key| key.is_a?(String) }
      add(path, "mapping keys must be strings") unless non_string_keys.empty?

      keys = record.keys.grep(String)
      unknown = keys - schema.known_keys
      missing = schema.required_keys - keys
      add(path, "unknown root key(s): #{unknown.join(', ')}") unless unknown.empty?
      add(path, "missing required root key(s): #{missing.join(', ')}") unless missing.empty?

      add(path, "`#{schema.id_key}` must be the first root key") unless keys.first == schema.id_key
      if keys.length >= Schema::APPROVAL_KEYS.length && keys.last(3) != Schema::APPROVAL_KEYS
        add(path, "approval metadata must be the final adjacent keys: approved, reviewer_id, review_date")
      end

      expected_order = schema.known_keys.select { |key| keys.include?(key) }
      add(path, "root keys are not in the documented schema order") unless keys == expected_order
    end

    def validate_identity(schema, record, filename_id, path)
      value = record[schema.id_key]
      if schema.key == "publications"
        string(value, schema.id_key, path, blank: false)
        citekey(value, schema.id_key, path) if value.is_a?(String)
        add(path, "publication_id must exactly match the filename citekey `#{filename_id}`") unless value == filename_id
      else
        positive_integer(value, schema.id_key, path)
        add(path, "#{schema.id_key} must match filename ID #{filename_id}") unless value.is_a?(Integer) && value.to_s == filename_id
      end
    end

    def validate_approval(record, path)
      approved = record["approved"]
      unless %w[APPROVED NOT\ APPROVED].include?(approved)
        add(path, "approved must be exactly `APPROVED` or `NOT APPROVED`")
        return
      end

      reviewer = record["reviewer_id"]
      review_date = record["review_date"]
      if approved == "APPROVED"
        positive_integer(reviewer, "reviewer_id", path)
        date_string(review_date, "review_date", path)
      else
        add(path, "reviewer_id must be null while NOT APPROVED") unless reviewer.nil?
        add(path, "review_date must be null while NOT APPROVED") unless review_date.nil?
      end
    end

    def validate_entity_fields(key, record, path)
      case key
      when "protocols" then validate_protocol(record, path)
      when "protocol_process_measures" then validate_protocol_measure(record, path)
      when "process_measures" then validate_process_measure(record, path)
      when "protocol_process_measures_logic" then nil
      when "contributors" then validate_contributor(record, path)
      when "leader_history" then validate_leader_history(record, path)
      when "institutions" then validate_institution(record, path)
      when "publications" then validate_publication(record, path)
      when "guidelines" then validate_guideline(record, path)
      when "meetings" then validate_meeting(record, path)
      when "meeting_sessions" then validate_agenda(record, path)
      when "resources" then validate_resource(record, path)
      end
    end

    def validate_protocol(record, path)
      integer_array(record["institution_id"], "institution_id", path, nonempty: true)
      nullable_string(record["contraindications"], "contraindications", path)
      if record["approved"] == "APPROVED"
        date_string(record["start_date"], "start_date", path)
        date_string(record["last_revision_date"], "last_revision_date", path)
      else
        nullable_date(record["start_date"], "start_date", path)
        nullable_date(record["last_revision_date"], "last_revision_date", path)
      end
      controlled(record["assignment_model"], "assignment_model", Schema::ASSIGNMENT_MODELS, path)
      integer_array(record["surgery_champion_id"], "surgery_champion_id", path)
      integer_array(record["anesthesiology_champion_id"], "anesthesiology_champion_id", path)
      integer_array(record["resource_id"], "resource_id", path)
      string_array(record["publication_id"], "publication_id", path, pattern: :citekey)
    end

    def validate_protocol_measure(record, path)
      positive_integer(record["protocol_id"], "protocol_id", path)
      positive_integer(record["process_measure_id"], "process_measure_id", path)
      letter = record["protocol_process_measure_letter"]
      if !letter.nil? && (!letter.is_a?(String) || !letter.match?(/\A[a-z]+\z/))
        add(path, "protocol_process_measure_letter must be null or lowercase ASCII letters")
      end
      nullable_positive_integer(record["protocol_process_measure_logic_id"], "protocol_process_measure_logic_id", path) if record.key?("protocol_process_measure_logic_id")
    end

    def validate_process_measure(record, path)
      positive_integer(record["process_measure_number"], "process_measure_number", path)
      controlled(record["phase_of_care"], "phase_of_care", Schema::PHASES, path)
    end

    def validate_contributor(record, path)
      %w[display_name given_name family_name].each { |key| string(record[key], key, path, blank: false) }
      %w[middle_name credentials orcid].each { |key| nullable_string(record[key], key, path) if record.key?(key) }
      string_array(record["title"], "title", path)
      integer_array(record["institution_id"], "institution_id", path, nonempty: true)
      image_path(record["profile_image_path"], "profile_image_path", path, prefix: "assets/images/contributors/", extensions: %w[.jpg .jpeg .png .webp]) if record.key?("profile_image_path") && !record["profile_image_path"].nil?
      email(record["email"], "email", path) if record.key?("email") && !record["email"].nil?
      %w[professional_profile_url pubmed_url].each { |key| url(record[key], key, path) if record.key?(key) && !record[key].nil? }
    end

    def validate_leader_history(record, path)
      positive_integer(record["leader_id"], "leader_id", path)
      string(record["position"], "position", path, blank: false)
      positive_integer(record["position_order"], "position_order", path)
      positive_integer(record["term_order"], "term_order", path)
      date_string(record["term_start"], "term_start", path)
      nullable_date(record["term_end"], "term_end", path)
    end

    def validate_institution(record, path)
      %w[name city country].each { |key| string(record[key], key, path, blank: false) }
      nullable_string(record["region"], "region", path) if record.key?("region")
      controlled(record["organization_type"], "organization_type", Schema::ORGANIZATION_TYPES, path)
      url(record["website"], "website", path, schemes: %w[https]) if record.key?("website") && !record["website"].nil?
      %w[logo_path logo_mark_path].each do |field|
        image_path(record[field], field, path, prefix: "assets/images/institutions/", extensions: %w[.svg .png .webp]) if record.key?(field) && !record[field].nil?
      end

      longitude = record["longitude"]
      latitude = record["latitude"]
      if longitude.nil? ^ latitude.nil?
        add(path, "longitude and latitude must both be numeric or both be null")
      elsif !longitude.nil?
        decimal_range(longitude, "longitude", -180, 180, path)
        decimal_range(latitude, "latitude", -90, 90, path)
      end
    end

    def validate_publication(record, path)
      positive_integer(record["rank"], "rank", path)
      string(record["title"], "title", path, blank: false)
      year(record["year"], "year", path)
      string(record["journal"], "journal", path, blank: false)
      controlled(record["publication_type"], "publication_type", Schema::PUBLICATION_TYPES, path)
      %w[doi pmid].each { |key| nullable_string(record[key], key, path) if record.key?(key) }
      %w[pubmed_url pdf_url].each { |key| url(record[key], key, path) if record.key?(key) && !record[key].nil? }
    end

    def validate_guideline(record, path)
      integer_array(record["author_id"], "author_id", path, nonempty: true)
      year(record["year"], "year", path)
      url(record["url"], "url", path) unless record["url"].nil?
      integer_array(record["resource_id"], "resource_id", path)
      publication_id = record["publication_id"]
      if !publication_id.nil?
        string(publication_id, "publication_id", path, blank: false)
        citekey(publication_id, "publication_id", path) if publication_id.is_a?(String)
      end
      if record["url"].nil? && Array(record["resource_id"]).empty? && publication_id.nil?
        add(path, "guideline requires at least one of url, resource_id, or publication_id")
      end
    end

    def validate_meeting(record, path)
      if record["approved"] == "APPROVED"
        %w[location city country timezone].each { |key| string(record[key], key, path, blank: false) }
        datetime_string(record["datetime"], "datetime", path)
      else
        %w[location city country timezone].each { |key| nullable_string(record[key], key, path) }
        nullable_datetime(record["datetime"], "datetime", path)
      end
      nullable_string(record["region"], "region", path) if record.key?("region")
      timezone(record["timezone"], "timezone", path)
      integer_array(record["contributor_id"], "contributor_id", path) if record.key?("contributor_id")
      integer_array(record["resource_id"], "resource_id", path) if record.key?("resource_id")
      url(record["meeting_url"], "meeting_url", path) if record.key?("meeting_url") && !record["meeting_url"].nil?
    end

    def validate_agenda(record, path)
      sessions = record["sessions"]
      unless sessions.is_a?(Array)
        add(path, "sessions must be a YAML array")
        return
      end

      seen_ids = {}
      sessions.each_with_index do |session, index|
        session_path = "#{path}:sessions[#{index}]"
        unless session.is_a?(Hash)
          add(session_path, "session must be a mapping")
          next
        end
        validate_nested_keys(session, SESSION_KEYS, SESSION_REQUIRED_KEYS, session_path)
        session_id = session["session_id"]
        expected = /\Am#{record["meeting_id"]}-s[0-9]{2,}\z/
        unless session_id.is_a?(String) && session_id.match?(expected)
          add(session_path, "session_id must match m#{record['meeting_id']}-s<zero-padded-sequence>")
        end
        add(session_path, "duplicate session_id `#{session_id}`") if seen_ids.key?(session_id)
        seen_ids[session_id] = true
        controlled(session["session_type"], "session_type", Schema::SESSION_TYPES, session_path)
        date_string(session["date"], "date", session_path)
        time_string(session["start_time"], "start_time", session_path) if session.key?("start_time") && !session["start_time"].nil?
        time_string(session["end_time"], "end_time", session_path) if session.key?("end_time") && !session["end_time"].nil?
        %w[track location].each { |key| nullable_string(session[key], key, session_path) if session.key?(key) }
        validate_session_contributors(session["contributors"], session_id, session_path) if session.key?("contributors")
        integer_array(session["resource_id"], "resource_id", session_path) if session.key?("resource_id")
        validate_session_translations(session["translations"], session_path, record["approved"] == "APPROVED")
      end
    end

    def validate_session_contributors(contributors, session_id, path)
      unless contributors.is_a?(Array)
        add(path, "contributors must be a YAML array")
        return
      end
      seen = {}
      contributors.each_with_index do |relationship, index|
        item_path = "#{path}:contributors[#{index}]"
        unless relationship.is_a?(Hash)
          add(item_path, "contributor relationship must be a mapping")
          next
        end
        validate_nested_keys(relationship, SESSION_CONTRIBUTOR_KEYS, SESSION_CONTRIBUTOR_KEYS, item_path, exact: true)
        positive_integer(relationship["contributor_id"], "contributor_id", item_path)
        controlled(relationship["role"], "role", Schema::SESSION_ROLES, item_path)
        tuple = [session_id, relationship["contributor_id"], relationship["role"]]
        add(item_path, "duplicate (session_id, contributor_id, role) relationship") if seen.key?(tuple)
        seen[tuple] = true
      end
    end

    def validate_session_translations(value, path, approved)
      fields = { "title" => :string_or_null, "details" => :string_or_null }
      validate_translation_mapping(value, fields, "#{path}:translations")
      return unless value.is_a?(Hash)

      extras = value.keys.map(&:to_s) - locales
      add(path, "session translations contains unconfigured locale(s): #{extras.join(', ')}") unless extras.empty?
      english = value["en"]
      if english.is_a?(Hash)
        value.each do |locale, localized|
          next if locale == "en" || !localized.is_a?(Hash)
          fields.each_key do |field|
            english_value = english[field]
            localized_value = localized[field]
            if english_value.nil? != localized_value.nil?
              add(path, "session translations.#{locale}.#{field} must preserve English null/populated state")
            elsif !english_value.nil? && english_value.class != localized_value.class
              add(path, "session translations.#{locale}.#{field} must have the same type as English")
            end
          end
        end
      end
      value.each do |locale, localized|
        next unless localized.is_a?(Hash)
        details = localized["details"]
        if details.is_a?(String) && (details.match?(/\{[{%]/) || details.match?(/<\/?[A-Za-z][^>]*>/))
          add(path, "session translations.#{locale}.details may not contain Liquid or raw HTML")
        end
      end

      return unless approved && english.is_a?(Hash)

      title = english["title"]
      add(path, "approved session requires a nonblank English title") unless nonblank_string?(title)
    end

    def validate_resource(record, path)
      authors = integer_array(record["author_id"], "author_id", path)
      institutions = integer_array(record["institution_id"], "institution_id", path)
      if Array(authors).empty? && Array(institutions).empty?
        add(path, "resource requires at least one author_id or institution_id")
      end
      file_path = record["file_path"]
      external_url = record["external_url"]
      if file_path.nil? && external_url.nil?
        add(path, "resource requires exactly one of file_path or external_url")
      elsif !file_path.nil? && !external_url.nil?
        add(path, "resource may define only one of file_path or external_url")
      end
      repository_path(file_path, "file_path", path, prefix: "assets/resources/") unless file_path.nil?
      url(external_url, "external_url", path) unless external_url.nil?
      mime(record["file_type"], "file_type", path)
      date_string(record["author_date"], "author_date", path)
    end

    def validate_translations(entity_key, value, fields, path)
      validate_translation_mapping(value, fields, "#{path}:translations")
      return unless value.is_a?(Hash)

      if value.keys.any? { |locale| !locales.include?(locale.to_s) }
        extras = value.keys.map(&:to_s) - locales
        add(path, "translations contains unconfigured locale(s): #{extras.join(', ')}") unless extras.empty?
      end

      english = value["en"]
      return unless english.is_a?(Hash)

      if value.keys.length > 1
        value.each do |locale, localized|
          next if locale == "en" || !localized.is_a?(Hash)
          fields.each_key do |field|
            english_value = english[field]
            localized_value = localized[field]
            if english_value.nil? != localized_value.nil?
              add(path, "translations.#{locale}.#{field} must preserve English null/populated state")
            elsif english_value.is_a?(Array) && localized_value.is_a?(Array) && english_value.length != localized_value.length
              add(path, "translations.#{locale}.#{field} must preserve English array length and index structure")
            elsif !english_value.nil? && english_value.class != localized_value.class
              add(path, "translations.#{locale}.#{field} must have the same type as English")
            end
          end
        end
      end

      apply_approved_translation_requirements(entity_key, value, path)
    end

    def apply_approved_translation_requirements(entity_key, translations, path)
      # The root record is not passed here, so retrieve approval through the
      # marker installed temporarily by validate_translation_mapping's caller.
      return unless @current_approved == "APPROVED"
      english = translations.is_a?(Hash) ? translations["en"] : nil
      return unless english.is_a?(Hash)

      Array(APPROVED_REQUIRED_TRANSLATIONS[entity_key]).each do |field|
        add(path, "approved #{entity_key} requires nonblank translations.en.#{field}") unless nonblank_string?(english[field])
      end
      if entity_key == "protocols"
        stakeholders = english["included_stakeholders"]
        unless stakeholders.is_a?(Array) && !stakeholders.empty?
          add(path, "approved protocol requires a nonempty translations.en.included_stakeholders")
        end
      end
    end

    def validate_translation_mapping(value, fields, path)
      unless value.is_a?(Hash)
        add(path, "must be a locale-keyed mapping")
        return
      end
      add(path, "must contain translations.en") unless value.key?("en")

      value.each do |locale, localized|
        locale_path = "#{path}.#{locale}"
        unless locale.is_a?(String) && locale.match?(/\A[a-z][a-z0-9-]*\z/)
          add(path, "translation locale keys must be configured lowercase locale strings")
        end
        unless localized.is_a?(Hash)
          add(locale_path, "must be a mapping")
          next
        end
        validate_nested_keys(localized, fields.keys, fields.keys, locale_path, exact: true)
        fields.each do |field, type|
          translation_value(localized[field], type, "#{locale_path}.#{field}")
        end
      end
    end

    def translation_value(value, type, path)
      case type
      when :string_or_null
        add(path, "must be null or a nonblank string") unless value.nil? || nonblank_string?(value)
      when :string_array
        unless value.is_a?(Array) && value.all? { |item| nonblank_string?(item) }
          add(path, "must be an array of nonblank strings")
        end
      end
    end

    def validate_nested_keys(mapping, known, required, path, exact: false)
      keys = mapping.keys
      add(path, "mapping keys must be strings") unless keys.all? { |key| key.is_a?(String) }
      unknown = keys.grep(String) - known
      missing = required - keys
      add(path, "unknown key(s): #{unknown.join(', ')}") unless unknown.empty?
      add(path, "missing key(s): #{missing.join(', ')}") unless missing.empty?
      expected = known.select { |key| keys.include?(key) }
      add(path, "keys are not in documented order") unless keys == expected
      add(path, "must contain exactly #{known.join(', ')}") if exact && keys != known
    end

    def positive_integer(value, field, path)
      add(path, "#{field} must be a positive YAML integer") unless value.is_a?(Integer) && value.positive?
      value
    end

    def nullable_positive_integer(value, field, path)
      positive_integer(value, field, path) unless value.nil?
    end

    def integer_array(value, field, path, nonempty: false)
      unless value.is_a?(Array)
        add(path, "#{field} must be a YAML array of positive integers")
        return nil
      end
      add(path, "#{field} must not be empty") if nonempty && value.empty?
      value.each { |item| positive_integer(item, "#{field} member", path) }
      add(path, "#{field} contains duplicate members") if value.uniq.length != value.length
      value
    end

    def string_array(value, field, path, nonempty: false, pattern: nil)
      unless value.is_a?(Array)
        add(path, "#{field} must be a YAML array of strings")
        return nil
      end
      add(path, "#{field} must not be empty") if nonempty && value.empty?
      value.each do |item|
        string(item, "#{field} member", path, blank: false)
        citekey(item, "#{field} member", path) if pattern == :citekey && item.is_a?(String)
      end
      add(path, "#{field} contains duplicate members") if value.uniq.length != value.length
      value
    end

    def string(value, field, path, blank: true)
      unless value.is_a?(String)
        add(path, "#{field} must be a string")
        return nil
      end
      add(path, "#{field} must not be blank") if !blank && value.strip.empty?
      value
    end

    def nullable_string(value, field, path)
      string(value, field, path, blank: false) unless value.nil?
    end

    def date_string(value, field, path)
      unless value.is_a?(String) && value.match?(/\A[0-9]{4}-[0-9]{2}-[0-9]{2}\z/)
        add(path, "#{field} must be a quoted YYYY-MM-DD string")
        return
      end
      Date.iso8601(value)
    rescue Date::Error
      add(path, "#{field} is not a valid calendar date")
    end

    def nullable_date(value, field, path)
      date_string(value, field, path) unless value.nil?
    end

    def nullable_datetime(value, field, path)
      datetime_string(value, field, path) unless value.nil?
    end

    def datetime_string(value, field, path)
      unless value.is_a?(String) && value.match?(/\A[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}\z/)
        add(path, "#{field} must be a quoted YYYY-MM-DD HH:MM string")
        return
      end
      DateTime.strptime(value, "%Y-%m-%d %H:%M")
    rescue Date::Error
      add(path, "#{field} is not a valid local datetime")
    end

    def time_string(value, field, path)
      unless value.is_a?(String) && value.match?(/\A(?:[01][0-9]|2[0-3]):[0-5][0-9]\z/)
        add(path, "#{field} must be a quoted 24-hour HH:MM string")
      end
    end

    def year(value, field, path)
      add(path, "#{field} must be a four-digit YAML integer") unless value.is_a?(Integer) && value.between?(1000, 9999)
    end

    def controlled(value, field, allowed, path)
      add(path, "#{field} must be one of: #{allowed.join(', ')}") unless allowed.include?(value)
    end

    def citekey(value, field, path)
      add(path, "#{field} is not a valid case-sensitive BibTeX citekey") unless value.match?(/\A[A-Za-z0-9][A-Za-z0-9_.:+\/-]*\z/)
    end

    def mime(value, field, path)
      add(path, "#{field} must be a valid MIME type") unless value.is_a?(String) && value.match?(%r{\A[a-z0-9][a-z0-9!#$&^_.+-]*/[a-z0-9][a-z0-9!#$&^_.+-]*\z}i)
    end

    def email(value, field, path)
      add(path, "#{field} must be a plausible public email address") unless value.is_a?(String) && value.match?(/\A[^\s@]+@[^\s@]+\.[^\s@]+\z/)
    end

    def url(value, field, path, schemes: %w[http https])
      unless value.is_a?(String)
        add(path, "#{field} must be a URL string or null")
        return
      end
      uri = URI.parse(value)
      add(path, "#{field} must be an absolute #{schemes.join('/')} URL") unless schemes.include?(uri.scheme) && uri.host && !uri.host.empty?
    rescue URI::InvalidURIError
      add(path, "#{field} is not a valid URL")
    end

    def timezone(value, field, path)
      return unless value.is_a?(String)
      segments = value.split("/")
      unless value.match?(%r{\A[A-Za-z][A-Za-z0-9_+.-]*/[A-Za-z0-9_+./-]+\z}) &&
             segments.none? { |segment| segment.empty? || segment == "." || segment == ".." }
        add(path, "#{field} must be an IANA timezone name")
        return
      end

      add(path, "#{field} does not resolve to a known IANA timezone") unless known_timezone?(value)
    end

    def known_timezone?(value)
      begin
        require "tzinfo"
        TZInfo::Timezone.get(value)
      rescue LoadError
        return ZONEINFO_ROOTS.any? do |root|
          candidate = File.expand_path(value, root)
          candidate.start_with?(root + File::SEPARATOR) && File.file?(candidate)
        end
      rescue TZInfo::InvalidTimezoneIdentifier
        return false
      end
      true
    end

    def decimal_range(value, field, minimum, maximum, path)
      unless value.is_a?(Numeric) && value.finite? && value.between?(minimum, maximum)
        add(path, "#{field} must be numeric in #{minimum}..#{maximum}")
      end
    end

    def repository_path(value, field, path, prefix:, extensions: nil)
      unless value.is_a?(String) && !value.strip.empty?
        add(path, "#{field} must be a nonblank repository-relative path")
        return
      end
      segments = value.split("/")
      unsafe = value.start_with?("/", "~") || value.include?("\\") || segments.include?("..") || value.match?(/\A[A-Za-z]:/)
      add(path, "#{field} contains an unsafe or absolute path") if unsafe
      add(path, "#{field} must be under #{prefix}") unless value.start_with?(prefix)
      if extensions && !extensions.include?(File.extname(value).downcase)
        add(path, "#{field} has an unsupported file extension")
      end
      absolute = File.expand_path(value, source)
      add(path, "#{field} escapes the repository source") unless absolute.start_with?(source + File::SEPARATOR)
      add(path, "#{field} does not resolve to a regular non-symlink file") unless File.file?(absolute) && !File.symlink?(absolute)
    end

    def image_path(value, field, path, prefix:, extensions:)
      repository_path(value, field, path, prefix: prefix, extensions: extensions)
      return unless value.is_a?(String) && !value.strip.empty?

      absolute = File.expand_path(value, source)
      return unless absolute.start_with?(source + File::SEPARATOR)
      return unless File.file?(absolute) && !File.symlink?(absolute)

      expected = ImageInspector.expected_format(value)
      info = ImageInspector.inspect(absolute)
      if info.format == :unknown
        add(path, "#{field} is not a recognized image file")
      elsif expected && info.format != expected
        add(path, "#{field} extension declares #{expected} but file bytes are #{info.format}")
      elsif info.bitmap? && (!info.width || !info.height)
        add(path, "#{field} has malformed or unsupported #{info.format} image headers")
      elsif info.format == :svg && !ImageInspector.safe_svg?(absolute)
        add(path, "#{field} SVG contains executable, external, or raster content")
      end
    end

    def nonblank_string?(value)
      value.is_a?(String) && !value.strip.empty?
    end

    def add(path, message)
      collector.add(path, message)
    end

    public

    # Approval-dependent translation checks need the root state but are kept
    # here so nested translation validation remains reusable for agenda items.
    def validate_with_approval(schema, record, path:, filename_id:)
      @current_approved = record.is_a?(Hash) ? record["approved"] : nil
      validate(schema, record, path: path, filename_id: filename_id)
    ensure
      @current_approved = nil
    end
  end
end
