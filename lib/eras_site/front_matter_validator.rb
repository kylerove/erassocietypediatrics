# frozen_string_literal: true

require "find"
require_relative "raw_yaml"

module ErasSite
  PageRecord = Struct.new(
    :path,
    :relative_path,
    :family_stem,
    :locale,
    :data,
    :citation_keys,
    keyword_init: true
  )

  class FrontMatterValidator
    COMMON_KEYS = %w[layout title description permalink lang translation_key breadcrumbs toc].freeze
    ENTITY_KEYS = %w[protocol_id meeting_id].freeze
    EXCLUDED_ROOTS = %w[
      .git .github .jekyll-cache .sass-cache .bundle _site vendor tmp outputs
      renv deploy docs test lib assets _assets _data _includes _layouts _plugins
      _r _references
    ].freeze
    DEFAULT_LAYOUTS = %w[
      default page home error legal contact contribute search listing
      protocols protocol protocol_compare process_measures guidelines meetings
      meeting publications contributors leadership institutions
    ].freeze
    TOP_LEVEL_REPOSITORY_DOCS = %w[README.md THIRD_PARTY_NOTICES.md].freeze

    attr_reader :source, :locales, :collector, :layout_allowlist

    def initialize(source:, locales:, collector:, layout_allowlist: nil)
      @source = File.expand_path(source)
      @locales = locales.map(&:to_s)
      @collector = collector
      @layout_allowlist = Array(layout_allowlist || DEFAULT_LAYOUTS).map(&:to_s)
    end

    def validate
      pages = markdown_paths.filter_map { |path| validate_file(path) }
      validate_families(pages)
      validate_breadcrumb_targets(pages)
      pages.freeze
    end

    private

    def markdown_paths
      paths = []
      Find.find(source) do |path|
        relative = relative_path(path)
        next if relative == "."

        root = relative.split(File::SEPARATOR, 2).first
        if File.directory?(path) && EXCLUDED_ROOTS.include?(root)
          Find.prune
          next
        end
        next unless File.file?(path)
        next if File.basename(path).casecmp("README.md").zero?
        next if !relative.include?(File::SEPARATOR) && TOP_LEVEL_REPOSITORY_DOCS.include?(relative)
        next unless path.end_with?(".md", ".markdown")

        paths << path
      end
      paths.sort
    end

    def validate_file(path)
      relative = relative_path(path)
      bytes = File.binread(path)
      text = RawYaml.validate_encoding_and_lines(bytes, relative, collector)
      return unless text

      unless text.start_with?("---\n")
        add(relative, "routable Markdown must begin on byte one with a `---` YAML delimiter")
        return
      end

      lines = text.lines
      closing_index = (1...lines.length).find { |index| lines[index] == "---\n" || (index == lines.length - 1 && lines[index] == "---") }
      unless closing_index
        add(relative, "front matter is missing its exact closing `---` delimiter")
        return
      end
      yaml = lines[1...closing_index].join
      data = RawYaml.parse(yaml, label: "#{relative}:front matter", expected_root: :mapping, collector: collector)
      return unless data.is_a?(Hash)

      locale, family_stem = validate_filename(relative)
      validate_keys(data, relative)
      validate_values(data, relative, locale)
      validate_entity_page(data, relative, locale)
      PageRecord.new(
        path: path,
        relative_path: relative,
        family_stem: family_stem,
        locale: locale,
        data: data,
        citation_keys: [].freeze
      )
    end

    def validate_filename(relative)
      if relative.end_with?(".markdown")
        add(relative, "routable content must use the `.md` extension")
        return [nil, relative.sub(/\.markdown\z/, "")]
      end
      locale = locales.sort_by { |candidate| -candidate.length }
                      .find { |candidate| relative.end_with?("-#{candidate}.md") }
      unless locale
        add(relative, "routable filename must end in `-<locale>.md`")
        return [nil, relative.sub(/\.md\z/, "")]
      end
      [locale, relative.sub(/-#{Regexp.escape(locale)}\.md\z/, "")]
    end

    def validate_keys(data, relative)
      keys = data.keys
      add(relative, "front-matter keys must be strings") unless keys.all? { |key| key.is_a?(String) }
      string_keys = keys.grep(String)
      unknown = string_keys - COMMON_KEYS - ENTITY_KEYS
      missing = COMMON_KEYS - string_keys
      add(relative, "unknown front-matter key(s): #{unknown.join(', ')}") unless unknown.empty?
      add(relative, "missing front-matter key(s): #{missing.join(', ')}") unless missing.empty?

      expected = COMMON_KEYS.dup
      id_key = if string_keys.include?("protocol_id")
                 "protocol_id"
               elsif string_keys.include?("meeting_id")
                 "meeting_id"
               end
      expected.insert(expected.index("breadcrumbs"), id_key) if id_key
      expected.select! { |key| string_keys.include?(key) }
      add(relative, "front-matter keys are not in the standardized order") unless string_keys == expected
    end

    def validate_values(data, relative, filename_locale)
      layout = data["layout"]
      nonblank_string(layout, "layout", relative)
      add(relative, "layout `#{layout}` is not validator-allowlisted") if layout.is_a?(String) && !layout_allowlist.include?(layout)

      %w[title description].each do |key|
        value = data[key]
        nonblank_string(value, key, relative)
        next unless value.is_a?(String)
        add(relative, "#{key} must be one line of plain text without Markdown, HTML, or Liquid") unless plain_metadata?(value)
      end

      permalink = data["permalink"]
      nonblank_string(permalink, "permalink", relative)
      validate_permalink(permalink, "permalink", relative) if permalink.is_a?(String)

      lang = data["lang"]
      nonblank_string(lang, "lang", relative)
      add(relative, "lang `#{lang}` is not configured") if lang.is_a?(String) && !locales.include?(lang)
      if filename_locale && lang != filename_locale
        add(relative, "filename locale `#{filename_locale}` must exactly match lang `#{lang}`")
      end

      translation_key = data["translation_key"]
      unless translation_key.is_a?(String) && translation_key.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
        add(relative, "translation_key must be nonblank lowercase ASCII kebab-case")
      end

      add(relative, "toc must be an unquoted YAML Boolean") unless data["toc"] == true || data["toc"] == false
      validate_breadcrumbs(data["breadcrumbs"], permalink, relative)
    end

    def validate_breadcrumbs(value, permalink, relative)
      unless value.is_a?(Array) && !value.empty?
        add(relative, "breadcrumbs must be a nonempty ordered YAML list")
        return
      end

      value.each_with_index do |crumb, index|
        path = "#{relative}:breadcrumbs[#{index}]"
        unless crumb.is_a?(Hash)
          add(path, "breadcrumb must be a mapping")
          next
        end
        unless crumb.keys == %w[title permalink]
          add(path, "breadcrumb must contain exactly title then permalink")
        end
        nonblank_string(crumb["title"], "title", path)
        validate_permalink(crumb["permalink"], "permalink", path) if crumb["permalink"].is_a?(String)
      end

      first = value.first
      last = value.last
      add(relative, "the first breadcrumb must represent Home at `/`") unless first.is_a?(Hash) && first["permalink"] == "/"
      add(relative, "the final breadcrumb permalink must equal the page permalink") unless last.is_a?(Hash) && last["permalink"] == permalink
      add(relative, "home page must retain exactly its one Home breadcrumb") if permalink == "/" && value.length != 1
    end

    def validate_entity_page(data, relative, locale)
      layout = data["layout"]
      protocol_id = data["protocol_id"]
      meeting_id = data["meeting_id"]
      if layout == "protocol"
        positive_integer(protocol_id, "protocol_id", relative)
        add(relative, "protocol pages may not contain meeting_id") if data.key?("meeting_id")
        add(relative, "protocol pages must live under `_protocols/`") unless relative.start_with?("_protocols/")
        expected = /\A#{Regexp.escape(protocol_id.to_s)}-.+-#{Regexp.escape(locale.to_s)}\.md\z/
        add(relative, "protocol filename must begin with its protocol_id and end in its locale") unless File.basename(relative).match?(expected)
        add(relative, "protocol translation_key must be `protocol-#{protocol_id}`") unless data["translation_key"] == "protocol-#{protocol_id}"
      elsif layout == "meeting"
        positive_integer(meeting_id, "meeting_id", relative)
        add(relative, "meeting pages may not contain protocol_id") if data.key?("protocol_id")
        add(relative, "meeting pages must live under `_meetings/`") unless relative.start_with?("_meetings/")
        expected = "meeting-#{meeting_id}-#{locale}.md"
        add(relative, "meeting filename must be `#{expected}`") unless File.basename(relative) == expected
        add(relative, "meeting translation_key must be `meeting-#{meeting_id}`") unless data["translation_key"] == "meeting-#{meeting_id}"
      else
        add(relative, "protocol_id is prohibited outside the protocol layout") if data.key?("protocol_id")
        add(relative, "meeting_id is prohibited outside the meeting layout") if data.key?("meeting_id")
        add(relative, "records under `_protocols/` must use the protocol layout") if relative.start_with?("_protocols/")
        add(relative, "records under `_meetings/` must use the meeting layout") if relative.start_with?("_meetings/")
      end
    end

    def validate_families(pages)
      pages.group_by(&:family_stem).each_value do |same_stem|
        keys = same_stem.map { |page| page.data["translation_key"] }.uniq
        if keys.length > 1
          same_stem.each { |page| add(page.relative_path, "one base-stem translation family may not use different translation_key values") }
        end
      end

      by_key = pages.group_by { |page| page.data["translation_key"] }
      by_key.each do |translation_key, family|
        next unless translation_key.is_a?(String)

        stems = family.map(&:family_stem).uniq
        if stems.length != 1
          family.each { |page| add(page.relative_path, "translation_key `#{translation_key}` is reused by unrelated base-stem families") }
        end
        duplicate_locales = family.group_by(&:locale).select { |locale, members| locale && members.length > 1 }
        duplicate_locales.each_key do |locale|
          family.each { |page| add(page.relative_path, "translation family has more than one `#{locale}` file") }
        end
        unless family.any? { |page| page.locale == "en" }
          family.each { |page| add(page.relative_path, "translation family must retain an English `-en.md` source") }
        end

        baseline = family.first
        family.drop(1).each do |page|
          invariant_values(baseline).each do |name, expected|
            actual = invariant_values(page).fetch(name)
            add(page.relative_path, "translation-family invariant `#{name}` drifts from #{baseline.relative_path}") unless actual == expected
          end
        end
      end

      pages.group_by { |page| page.data["permalink"] }.each_value do |same_permalink|
        next if same_permalink.length < 2
        next if same_permalink.map { |page| page.data["translation_key"] }.uniq.length == 1
        same_permalink.each { |page| add(page.relative_path, "permalink is duplicated outside one translation family") }
      end
    end

    def invariant_values(page)
      data = page.data
      {
        "layout" => data["layout"],
        "permalink" => data["permalink"],
        "translation_key" => data["translation_key"],
        "toc" => data["toc"],
        "breadcrumb permalinks" => Array(data["breadcrumbs"]).filter_map { |crumb| crumb["permalink"] if crumb.is_a?(Hash) },
        "protocol_id" => data["protocol_id"],
        "meeting_id" => data["meeting_id"]
      }
    end

    def validate_breadcrumb_targets(pages)
      routes = pages.map { |page| page.data["permalink"] }.select { |value| value.is_a?(String) }.uniq
      pages.each do |page|
        crumbs = page.data["breadcrumbs"]
        next unless crumbs.is_a?(Array)
        crumbs[0...-1].each do |crumb|
          next unless crumb.is_a?(Hash)
          target = crumb["permalink"]
          add(page.relative_path, "breadcrumb ancestor `#{target}` does not resolve to a routable page") unless routes.include?(target)
        end
      end
    end

    def validate_permalink(value, field, relative)
      unless value.start_with?("/") && !value.start_with?("//") && !value.match?(/[?#]/) && !value.include?("\\") && !value.split("/").include?("..")
        add(relative, "#{field} must be a safe root-relative route without query or fragment")
        return
      end
      first_segment = value.split("/").reject(&:empty?).first
      if locales.include?(first_segment) && value != "/"
        add(relative, "#{field} may not contain a Polyglot locale prefix")
      end
      unless value.end_with?("/") || File.basename(value).include?(".")
        add(relative, "#{field} must normally end with `/` unless deliberately file-like")
      end
    end

    def plain_metadata?(value)
      !value.include?("\n") &&
        !value.match?(/\{[{%]|<\/?[A-Za-z][^>]*>|\[[^\]]+\]\([^\)]+\)|`|\*\*|__|^\s*#/)
    end

    def nonblank_string(value, field, relative)
      add(relative, "#{field} must be a nonblank string") unless value.is_a?(String) && !value.strip.empty?
    end

    def positive_integer(value, field, relative)
      add(relative, "#{field} must be a positive YAML integer") unless value.is_a?(Integer) && value.positive?
    end

    def relative_path(path)
      path.delete_prefix(source + File::SEPARATOR)
    end

    def add(path, message)
      collector.add(path, message)
    end
  end
end
