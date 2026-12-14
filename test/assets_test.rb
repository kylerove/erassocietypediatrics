# frozen_string_literal: true

require_relative "test_helper"
require "csv"
require "rexml/document"
require "yaml"
require_relative "../_plugins/eras_assets"

class AssetsTest < Minitest::Test
  def social_template
    File.binread(File.expand_path("../assets/images/brand/social/eras-pediatrics-social-card-template.svg", __dir__))
  end

  def test_social_card_escapes_and_wraps_effective_metadata
    title = "A very long ERAS® protocol title with <unsafe> & characters that must wrap across lines"
    description = "A source-backed description with <markup> & characters that cannot become SVG elements."
    rendered = ErasSite::SocialCards.render(
      social_template,
      title: title,
      description: description,
      label: "ERAS® Society Pediatrics"
    )

    REXML::Document.new(rendered)
    refute_includes rendered, "{{ page."
    refute_includes rendered, "erassocietypediatrics.org"
    refute_includes rendered, "<unsafe>"
    assert_includes rendered, "&lt;unsafe&gt;"
    assert_operator rendered.scan("<tspan").length, :>=, 4
  end

  def test_social_card_output_is_deterministic
    options = {
      title: "ERAS® Society Pediatrics",
      description: "Pediatric enhanced recovery resources.",
      label: "ERAS® Society Pediatrics"
    }
    assert_equal(
      ErasSite::SocialCards.render(social_template, **options),
      ErasSite::SocialCards.render(social_template, **options)
    )
  end

  def test_social_card_constrains_long_tokens_and_reserves_footer_space
    rendered = ErasSite::SocialCards.render(
      social_template,
      title: "A" * 120,
      description: "Two concise description lines that remain above the footer label even with a three-line title.",
      label: "ERAS® Society Pediatrics"
    )

    title_block = rendered.match(%r{<text x="90" y="270".*?</text>}m).to_s
    title_lines = title_block.scan(/<tspan[^>]*>(.*?)<\/tspan>/).flatten
    assert_equal 3, title_lines.length
    assert title_lines.all? { |line| line.delete_suffix("…").length <= 34 }
    assert_includes rendered, %(y="454")
    assert_includes rendered, %(y="568")
  end

  def test_search_generation_uses_plain_json_records
    page = Struct.new(:data, :url).new(
      {
        "title" => "Protocols",
      "description" => "Browse protocols.",
        "translation_key" => "protocols",
        "layout" => "protocols",
        "lang" => "en"
      },
      "/protocols/"
    )
    record = {
      "title" => page.data.fetch("title"),
      "description" => page.data.fetch("description"),
      "url" => page.url,
      "translation_key" => page.data.fetch("translation_key"),
      "type" => page.data.fetch("layout")
    }
    json = JSON.generate([record])
    assert_equal "/protocols/", JSON.parse(json).first.fetch("url")
    refute_match(/approved|reviewer_id/, json)
  end

  def test_meeting_parent_title_is_searchable
    site = Struct.new(:data).new(
      {
        "eras" => {
          "published" => {
            "meetings" => [
              {
                "eras_id" => "8",
                "eras_url" => "/meetings/example/",
                "location" => "Upper 5AB",
                "city" => "San Diego",
                "country" => "United States",
                "datetime" => "2021-10-09 07:45",
                "translations" => {
                  "en" => {
                    "title" => "Pediatric Enhanced Recovery Pathways",
                    "parent_meeting" => "ANESTHESIOLOGY® 2021"
                  }
                }
              }
            ]
          }
        },
        "translations" => [{ "language" => "en", "meetings" => "Meetings" }]
      }
    )

    record = ErasSite::AssetsGenerator.new.send(:entity_search_records, site, "en").fetch(0)

    assert_equal "Pediatric Enhanced Recovery Pathways", record.fetch("title")
    assert_includes record.fetch("description"), "ANESTHESIOLOGY® 2021"
  end

  def test_font_awesome_font_is_a_material_subset_of_declared_icons
    stylesheet = File.read(
      File.expand_path("../assets/vendor/fontawesome/fontawesome-solid.min.css", __dir__)
    )
    font_path = File.expand_path(
      "../assets/vendor/fontawesome/webfonts/fa-solid-900.woff2",
      __dir__
    )
    expected_selectors = {
      "fa-arrow-right" => "f061",
      "fa-arrow-up-right-from-square" => "f08e",
      "fa-bars" => "f0c9",
      "fa-book" => "f02d",
      "fa-book-open" => "f518",
      "fa-calendar-days" => "f073",
      "fa-circle-info" => "f05a",
      "fa-circle-play" => "f144",
      "fa-file" => "f15b",
      "fa-file-lines" => "f15c",
      "fa-file-pdf" => "f1c1",
      "fa-file-powerpoint" => "f1c4",
      "fa-file-word" => "f1c2",
      "fa-file-zipper" => "f1c6",
      "fa-globe" => "f0ac",
      "fa-magnifying-glass" => "f002",
      "fa-route" => "f4d7",
      "fa-triangle-exclamation" => "f071",
      "fa-xmark" => "f00d"
    }

    declared_selectors = stylesheet.scan(
      /[.]([a-z0-9-]+)::before\s*{\s*content:\s*"\\([0-9a-f]+)";/i
    ).to_h
    unicode_range = stylesheet[/unicode-range:\s*([^;]+);/i, 1]
    declared_codepoints = unicode_range.to_s.scan(/U[+]([0-9A-F]+)/i).flatten.map(&:downcase)
    font = File.binread(font_path)
    woff2_length = font.byteslice(8, 4).unpack1("N")
    uncompressed_sfnt_size = font.byteslice(16, 4).unpack1("N")

    assert_equal expected_selectors, declared_selectors
    assert_equal expected_selectors.values.sort, declared_codepoints.sort
    assert_equal "wOF2", font.byteslice(0, 4)
    assert_equal font.bytesize, woff2_length
    assert_operator font.bytesize, :<, 16 * 1024
    assert_operator uncompressed_sfnt_size, :<, 32 * 1024
  end

  def test_mobile_shell_keeps_search_language_and_no_script_navigation_available
    header = File.read(File.expand_path("../_includes/header.html", __dir__))
    stylesheet = File.read(File.expand_path("../assets/css/site.css", __dir__))

    assert_includes header, "mobile-language-selector"
    assert_includes header, "'/search/' | relative_url"
    assert_includes header, "data-nav-toggle"
    assert_match(/html:not\([.]js\) [.\w-]*utility-row\s*\{[^}]*display:\s*flex/m, stylesheet)
    assert_match(/[.]page-header [.]breadcrumb-item,[\s\S]*?color:\s*#fff;/, stylesheet)
  end

  def test_multicenter_filter_keeps_each_institution_as_a_separate_option
    layout = File.read(File.expand_path("../_layouts/protocols.html", __dir__))
    script = File.read(File.expand_path("../assets/js/site.js", __dir__))

    assert_includes layout, %(data-institution="{{ protocol.institution_id | join: '|' | escape }}")
    assert_includes layout, %(data-filter-option-field="institution")
    assert_includes script, %(field === "institution")
    assert_includes script, %(raw.split("|"))
  end

  def test_institution_surfaces_select_the_appropriate_logo_variant
    protocols = File.read(File.expand_path("../_layouts/protocols.html", __dir__))
    protocol = File.read(File.expand_path("../_layouts/protocol.html", __dir__))
    comparison = File.read(File.expand_path("../_layouts/protocol-compare.html", __dir__))
    institutions = File.read(File.expand_path("../_layouts/institutions.html", __dir__))

    [protocols, protocol, comparison].each do |layout|
      assert_includes layout, "institution.logo_mark_path | default: institution.logo_path"
    end
    assert_includes institutions, "institution.logo_path | default: institution.logo_mark_path"
  end

  def test_institutions_populate_both_logo_roles_together
    root = File.expand_path("..", __dir__)

    Dir[File.join(root, "_data/institutions/institution-*.yml")].each do |path|
      institution = YAML.safe_load_file(path, permitted_classes: [Date], aliases: false)
      has_lockup = institution["logo_path"].is_a?(String)
      has_mark = institution["logo_mark_path"].is_a?(String)

      assert_equal has_lockup, has_mark,
                   "#{File.basename(path)} must populate both logo display roles or neither"
    end
  end

  def test_institution_logo_inventory_is_documented_and_self_contained
    root = File.expand_path("..", __dir__)
    paths = Dir[File.join(root, "assets/images/institutions/*.{svg,png,webp}")].sort
    relative_paths = paths.map { |path| path.delete_prefix("#{root}/") }
    ledger = CSV.read(
      File.join(root, "docs/research/institution_logos/ingested_assets.csv"),
      headers: true
    )

    assert_equal relative_paths, ledger.map { |row| row.fetch("repository_path") }.sort
    paths.each do |path|
      if path.end_with?(".svg")
        assert ErasSite::ImageInspector.safe_svg?(path), "#{path} must be a self-contained vector SVG"
      else
        assert ErasSite::ImageInspector.inspect(path).bitmap?, "#{path} must be a valid raster image"
      end
    end
  end
end
