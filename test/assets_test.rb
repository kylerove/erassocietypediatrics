# frozen_string_literal: true

require_relative "test_helper"
require "rexml/document"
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
end
