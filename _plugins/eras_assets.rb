# frozen_string_literal: true

require "cgi"
require "digest"
require "fileutils"
require "jekyll"
require "json"
require "open3"

module ErasSite
  class GeneratedPage < Jekyll::PageWithoutAFile
    def initialize(site:, dir:, name:, content:, media_type: nil)
      super(site, site.source, dir, name)
      self.content = content
      data["layout"] = nil
      data["sitemap"] = false
      data["eras_generated"] = true
      data["media_type"] = media_type if media_type
    end
  end

  module SocialCards
    module_function

    TITLE_PATTERN = %r{  <text x="90" y="340".*?</text>\n}m.freeze
    DESCRIPTION_PATTERN = %r{  <text x="90" y="405".*?</text>\n}m.freeze
    LABEL_PATTERN = %r{  <text x="90" y="545".*?</text>\n}m.freeze

    def wrap(text, limit:, lines:)
      words = text.to_s.strip.split(/\s+/).flat_map do |word|
        characters = word.each_char.to_a
        characters.length > limit ? characters.each_slice(limit).map(&:join) : word
      end
      output = []
      current = +""

      words.each do |word|
        candidate = current.empty? ? word : "#{current} #{word}"
        if candidate.length <= limit || current.empty?
          current = candidate
        else
          output << current
          current = word
        end
      end
      output << current unless current.empty?

      if output.length > lines
        output = output.first(lines)
        output[-1] = output[-1][0, limit - 1].rstrip + "…"
      end
      output
    end

    def text_element(lines, x:, y:, step:, size:, color:, weight: nil)
      attributes = [
        %(x="#{x}"),
        %(y="#{y}"),
        %(fill="#{color}"),
        %(font-family="Arial, Helvetica, sans-serif"),
        %(font-size="#{size}")
      ]
      attributes << %(font-weight="#{weight}") if weight
      tspans = lines.each_with_index.map do |line, index|
        %(    <tspan x="#{x}" dy="#{index.zero? ? 0 : step}">#{CGI.escapeHTML(line)}</tspan>)
      end
      "  <text #{attributes.join(' ')}>\n#{tspans.join("\n")}\n  </text>\n"
    end

    def render(template, title:, description:, label:)
      template = template.dup.force_encoding(Encoding::UTF_8)
      unless template.valid_encoding?
        raise Jekyll::Errors::FatalException, "Social-card template is not valid UTF-8"
      end
      title_lines = wrap(title, limit: 34, lines: 3)
      description_lines = wrap(description, limit: 68, lines: 2)
      title_y = { 1 => 330, 2 => 300, 3 => 270 }.fetch(title_lines.length, 270)
      description_y = title_y + ((title_lines.length - 1) * 58) + 68

      rendered = template.sub(
        TITLE_PATTERN,
        text_element(title_lines, x: 90, y: title_y, step: 58, size: 52, color: "#FFFFFF", weight: 700)
      )
      rendered = rendered.sub(
        DESCRIPTION_PATTERN,
        text_element(description_lines, x: 90, y: description_y, step: 34, size: 25, color: "#DCEBFF", weight: 400)
      )
      rendered = rendered.sub(
        LABEL_PATTERN,
        text_element([label], x: 90, y: 568, step: 0, size: 22, color: "#FFFFFF", weight: 600)
      )

      if rendered.include?("{{ page.") || rendered == template
        raise Jekyll::Errors::FatalException,
              "Social-card template placeholders could not be replaced safely"
      end

      rendered.sub(
        "ERAS® Society Pediatrics social-card template",
        CGI.escapeHTML("#{title} — ERAS® Society Pediatrics")
      ).sub(
        "A branded template for generated canonical-page social previews.",
        CGI.escapeHTML(description)
      )
    end
  end

  class AssetsGenerator < Jekyll::Generator
    safe false
    priority :lowest

    def generate(site)
      site.data["eras"] ||= {}
      site.data["eras"]["asset_hashes"] = {
        "css" => asset_hash(site, "assets/css/site.css"),
        "js" => asset_hash(site, "assets/js/site.js")
      }
      pages = routable_items(site)
      generate_social_cards(site, pages)
      generate_search_indexes(site, pages)
    end

    private

    def asset_hash(site, relative_path)
      full_path = File.join(site.source, relative_path)
      File.file?(full_path) ? Digest::SHA256.file(full_path).hexdigest[0, 8] : nil
    end

    def routable_items(site)
      documents = site.collections.values.flat_map(&:docs)
      (site.pages + documents).select do |item|
        item.data["lang"] && item.data["translation_key"] && !item.data["eras_generated"]
      end
    end

    def generate_social_cards(site, items)
      return if items.empty?

      template_relative = site.config.fetch(
        "social_card_template",
        "assets/images/brand/social/eras-pediatrics-social-card-template.svg"
      )
      template_path = site.in_source_dir(template_relative)
      unless File.file?(template_path)
        raise Jekyll::Errors::FatalException,
              "Social-card template is missing: #{template_relative}"
      end
      template = File.binread(template_path).force_encoding(Encoding::UTF_8)
      label = site.config.fetch("social_card_label", site.config.fetch("title"))
      generated = []

      items.each do |item|
        lang = item.data.fetch("lang")
        key = item.data.fetch("translation_key")
        filename = "#{key}.svg"
        directory = File.join("assets", "generated", "social", lang)
        svg = SocialCards.render(
          template,
          title: item.data.fetch("title"),
          description: item.data.fetch("description", site.config.fetch("description")),
          label: label
        )
        site.pages << GeneratedPage.new(
          site: site,
          dir: directory,
          name: filename,
          content: svg,
          media_type: "image/svg+xml"
        )
        png_path = "/#{directory}/#{key}.png"
        item.data["eras_social_image"] = png_path
        generated << png_path
      end

      site.data["eras_generated_social_cards"] = generated
    end

    def generate_search_indexes(site, items)
      items.group_by { |item| item.data.fetch("lang") }.each do |lang, localized_items|
        records = localized_items.reject { |item| item.data["layout"] == "error" }.map do |item|
          {
            "title" => item.data.fetch("title"),
            "description" => item.data.fetch("description"),
            "url" => item.url,
            "translation_key" => item.data.fetch("translation_key"),
            "type" => ""
          }
        end
        records.concat(entity_search_records(site, lang))
        records.sort_by! { |record| [record.fetch("title").downcase, record.fetch("url")] }
        site.pages << GeneratedPage.new(
          site: site,
          dir: File.join("assets", "generated"),
          name: "search-index-#{lang}.json",
          content: JSON.pretty_generate(records) + "\n",
          media_type: "application/json"
        )
      end
    end

    def entity_search_records(site, lang)
      published = site.data.dig("eras", "published") || {}
      translation = Array(site.data["translations"]).find { |record| record["language"] == lang } || {}
      records = []

      Array(published["protocols"]).each do |protocol|
        localized = protocol.dig("translations", lang)
        next unless localized
        title = localized.fetch("protocol_name")
        names = Array(protocol["eras_institution_names"])
        title += " (#{names.join('; ')})" unless names.empty?
        records << search_record(title, localized["description"], protocol["eras_url"], "protocol-#{protocol['eras_id']}", translation["protocols"])
      end
      Array(published["meetings"]).each do |meeting|
        localized = meeting.dig("translations", lang)
        next unless localized
        description = [
          localized["parent_meeting"],
          meeting["location"],
          meeting["city"],
          meeting["country"],
          meeting["datetime"]
        ].compact.join(", ")
        records << search_record(localized.fetch("title"), description, meeting["eras_url"], "meeting-#{meeting['eras_id']}", translation["meetings"])
      end
      Array(published["guidelines"]).each do |guideline|
        localized = guideline.dig("translations", lang)
        next unless localized
        records << search_record(localized.fetch("title"), localized["description"], "/guidelines/#guideline-#{guideline['eras_id']}", "guideline-#{guideline['eras_id']}", translation["guidelines"])
      end
      Array(published["publications"]).each do |publication|
        localized = publication.dig("translations", lang) || {}
        description = [publication["journal"], publication["year"], localized["pediatric_eras_relevance"]].compact.join(" · ")
        records << search_record(publication.fetch("title"), description, publication["eras_url"], "publication-#{publication['eras_id']}", translation["publications"])
      end
      Array(published["contributors"]).each do |contributor|
        localized = contributor.dig("translations", lang) || {}
        description = [Array(contributor["title"]).join(", "), localized["specialty"], Array(contributor["eras_institution_names"]).join(", ")].compact.reject(&:empty?).join(" · ")
        records << search_record(contributor.fetch("display_name"), description, contributor["eras_url"], "contributor-#{contributor['eras_id']}", translation["contributors"])
      end
      Array(published["institutions"]).each do |institution|
        description = [institution["city"], institution["region"], institution["country"]].compact.join(", ")
        records << search_record(institution.fetch("name"), description, institution["eras_url"], "institution-#{institution['eras_id']}", translation["institutions"])
      end
      records
    end

    def search_record(title, description, url, translation_key, type)
      {
        "title" => title.to_s,
        "description" => description.to_s,
        "url" => url.to_s,
        "translation_key" => translation_key.to_s,
        "type" => type.to_s
      }
    end
  end

  class CollectStructuredReferencesTag < Liquid::Tag
    def render(context)
      page = context.environments.first["page"]
      cited = page["cited"] ||= []
      Array(page["eras_reference_keys"]).each do |key|
        cited << key unless cited.include?(key)
      end
      ""
    end
  end
end

Liquid::Template.register_tag(
  "eras_collect_structured_references",
  ErasSite::CollectStructuredReferencesTag
)

Jekyll::Hooks.register :site, :post_write do |site|
  Array(site.data["eras_generated_social_cards"]).each do |relative_png_path|
    png_path = site.in_dest_dir(relative_png_path.delete_prefix("/"))
    svg_path = png_path.sub(/[.]png\z/, ".svg")
    FileUtils.mkdir_p(File.dirname(png_path))
    command = [
      ENV.fetch("RSVG_CONVERT", "rsvg-convert"),
      "--width", "1200",
      "--height", "630",
      "--output", png_path,
      svg_path
    ]
    stdout, stderr, status = Open3.capture3(*command, chdir: site.dest)
    if status.success? && File.file?(png_path) && File.size?(png_path)
      FileUtils.rm_f(svg_path)
      next
    end

    details = stderr.strip.empty? ? stdout.strip : stderr.strip
    raise Jekyll::Errors::FatalException,
          "Social-card rasterization failed for #{relative_png_path}: #{details}"
  rescue Errno::ENOENT => error
    raise Jekyll::Errors::FatalException,
          "Social-card rasterizer could not start: #{error.message}"
  end
end
