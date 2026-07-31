# frozen_string_literal: true

require_relative "../test_helper"
require_relative "fixture_repository"

class FrontMatterTest < Minitest::Test
  include FixtureRepository

  def test_unknown_and_prohibited_front_matter_keys_fail
    build_complete_repository
    path = File.join(@tmpdir, "index-en.md")
    File.write(path, File.read(path).sub("toc: false", "thumbnail: home.png\ntoc: false"))
    assert_validation_error(/unknown front-matter key.*thumbnail/) { validate! }
  end

  def test_unsuffixed_and_markdown_extension_routes_fail
    build_complete_repository
    write("about.md", valid_page("About", "/about/", "about"))
    write("contact-en.markdown", valid_page("Contact", "/contact/", "contact"))
    error = assert_validation_error(/filename must end in `-<locale>\.md`/) { validate! }
    assert_match(/must use the `.md` extension/, error.message)
  end

  def test_filename_locale_must_match_lang
    build_complete_repository
    write("about-en.md", valid_page("About", "/about/", "about", lang: "es"))
    assert_validation_error(/filename locale `en` must exactly match lang `es`/) { validate! }
  end

  def test_breadcrumbs_must_be_complete_and_resolve
    build_complete_repository
    body = valid_page("About", "/about/", "about").sub(
      "  - title: About\n    permalink: /about/",
      "  - title: Missing\n    permalink: /missing/\n  - title: About\n    permalink: /about/"
    )
    write("about-en.md", body)
    assert_validation_error(/breadcrumb ancestor `\/missing\/` does not resolve/) { validate! }
  end

  def test_translation_siblings_enforce_invariants
    build_complete_repository
    write("about-en.md", valid_page("About", "/about/", "about"))
    write("about-es.md", valid_page("Acerca de", "/acerca/", "about", lang: "es"))
    write("_data/translations.yml", <<~YAML)
      - language: en
        home: Home
        protocols: Protocols
        references: References
      - language: es
        home: Inicio
        protocols: Protocolos
        references: Referencias
    YAML
    config = { "languages" => %w[en es], "timezone" => "America/Denver" }
    assert_validation_error(/translation-family invariant `permalink` drifts/) { validate!(config: config) }
  end

  def test_entity_page_id_must_resolve_and_title_is_deterministic
    build_complete_repository
    write("_protocols/1-urology-non-reconstruction-en.md", <<~MARKDOWN)
      ---
      layout: protocol
      title: Wrong protocol title
      description: A route description.
      permalink: /protocols/ech-pediatric-urology-urology-non-reconstruction/
      lang: en
      translation_key: protocol-1
      protocol_id: 1
      breadcrumbs:
        - title: Home
          permalink: /
        - title: Protocols
          permalink: /protocols/
        - title: Wrong title
          permalink: /protocols/ech-pediatric-urology-urology-non-reconstruction/
      toc: true
      ---
    MARKDOWN
    write("protocols-en.md", valid_page("Protocols", "/protocols/", "protocols", layout: "protocols"))
    assert_validation_error(/protocol page title must be `Urology Non-Reconstruction ERAS Protocol \(Example Children's Hospital\)`/) { validate! }
  end

  def test_protocol_final_breadcrumb_uses_localized_institution_short_name
    build_complete_repository
    write(
      "_protocols/1-urology-non-reconstruction-en.md",
      protocol_page(breadcrumb_title: "Urology Non-Reconstruction ERAS Protocol (Example Children's Hospital)")
    )
    write("protocols-en.md", valid_page("Protocols", "/protocols/", "protocols", layout: "protocols"))

    assert_validation_error(/protocol final breadcrumb title must be `Urology Non-Reconstruction ERAS Protocol \(ECH\)`/) do
      validate!
    end
  end

  def test_protocol_final_breadcrumb_falls_back_to_full_institution_name
    build_complete_repository
    institution = File.join(@tmpdir, "_data/institutions/institution-1.yml")
    File.write(institution, File.read(institution).sub("short_name: ECH", "short_name: null"))
    write(
      "_protocols/1-urology-non-reconstruction-en.md",
      protocol_page(
        breadcrumb_title: "Urology Non-Reconstruction ERAS Protocol (Example Children's Hospital)",
        permalink: "/protocols/example-children-s-hospital-pediatric-urology-urology-non-reconstruction/"
      )
    )
    write("protocols-en.md", valid_page("Protocols", "/protocols/", "protocols", layout: "protocols"))

    validate!
  end

  def test_protocol_permalink_matches_canonical_institution_specialty_and_name
    build_complete_repository
    page = protocol_page(
      breadcrumb_title: "Urology Non-Reconstruction ERAS Protocol (ECH)"
    ).gsub(
      "/protocols/ech-pediatric-urology-urology-non-reconstruction/",
      "/protocols/1/"
    )
    write("_protocols/1-urology-non-reconstruction-en.md", page)
    write("protocols-en.md", valid_page("Protocols", "/protocols/", "protocols", layout: "protocols"))

    assert_validation_error(
      %r{protocol permalink must be `/protocols/ech-pediatric-urology-urology-non-reconstruction/`}
    ) { validate! }
  end

  def test_meeting_page_title_matches_canonical_localized_title
    build_complete_repository
    write("meetings-en.md", valid_page("Meetings", "/meetings/", "meetings", layout: "meetings"))
    write("_meetings/meeting-1-en.md", <<~MARKDOWN)
      ---
      layout: meeting
      title: Contradictory meeting title
      description: Meeting details, program, contributors, and resources.
      permalink: /meetings/example-pediatric-meeting/
      lang: en
      translation_key: meeting-1
      meeting_id: 1
      breadcrumbs:
        - title: Home
          permalink: /
        - title: Meetings
          permalink: /meetings/
        - title: Contradictory meeting title
          permalink: /meetings/example-pediatric-meeting/
      toc: true
      ---
    MARKDOWN

    assert_validation_error(/meeting page title conflicts with its canonical localized meeting title/) { validate! }
  end

  def test_configured_layout_allowlist_is_enforced
    build_complete_repository
    config = {
      "languages" => ["en"],
      "timezone" => "America/Denver",
      "eras_foundation" => { "layouts" => ["page"] }
    }
    assert_validation_error(/layout `home` is not validator-allowlisted/) { validate!(config: config) }
  end

  private

  def protocol_page(
    breadcrumb_title:,
    permalink: "/protocols/ech-pediatric-urology-urology-non-reconstruction/"
  )
    <<~MARKDOWN
      ---
      layout: protocol
      title: Urology Non-Reconstruction ERAS Protocol (Example Children's Hospital)
      description: A route description for the institution-provided protocol.
      permalink: #{permalink}
      lang: en
      translation_key: protocol-1
      protocol_id: 1
      breadcrumbs:
        - title: Home
          permalink: /
        - title: Protocols
          permalink: /protocols/
        - title: #{breadcrumb_title}
          permalink: #{permalink}
      toc: true
      ---
    MARKDOWN
  end

  def valid_page(title, permalink, translation_key, lang: "en", layout: "page")
    <<~MARKDOWN
      ---
      layout: #{layout}
      title: #{title}
      description: A concise factual page description.
      permalink: #{permalink}
      lang: #{lang}
      translation_key: #{translation_key}
      breadcrumbs:
        - title: Home
          permalink: /
        - title: #{title}
          permalink: #{permalink}
      toc: false
      ---
    MARKDOWN
  end
end
