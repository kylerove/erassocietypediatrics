# frozen_string_literal: true

require_relative "test_helper"
require "jekyll/scholar"
require_relative "../_plugins/eras_presentation"

class PresentationTest < Minitest::Test
  FakeSite = Struct.new(:data, :collections, :pages, :time)

  def generate(entities, build_time: Time.utc(2026, 7, 15, 12, 0, 0), build_date: nil)
    site = FakeSite.new(
      {
        "entities" => entities,
        "derived" => { "contributor_relationships" => {} }
      },
      {},
      [],
      build_time
    )
    site.instance_variable_set(:@eras_foundation_result, Struct.new(:build_date).new(build_date)) if build_date
    ErasSite::PresentationGenerator.new.generate(site)
    site.data.fetch("eras")
  end

  def test_protocol_pathway_keeps_locale_maps_for_render_time_selection
    entities = {
      "institutions" => {
        "1" => {
          "institution_id" => 1,
          "name" => "Example Children's Hospital",
          "translations" => { "en" => { "short_name" => "Example" }, "es" => { "short_name" => "Ejemplo" } },
          "approved" => "APPROVED",
          "reviewer_id" => 9,
          "review_date" => "2026-07-15"
        }
      },
      "protocols" => {
        "1" => {
          "protocol_id" => 1,
          "institution_id" => [1],
          "publication_id" => [],
          "translations" => {
            "en" => { "protocol_name" => "Example pathway", "audit_people" => nil },
            "es" => { "protocol_name" => "Vía de ejemplo", "audit_people" => "Equipo clínico." }
          },
          "approved" => "APPROVED",
          "reviewer_id" => 9,
          "review_date" => "2026-07-15"
        }
      },
      "process_measures" => {
        "1" => {
          "process_measure_id" => 1,
          "process_measure_number" => 1,
          "phase_of_care" => "preop",
          "translations" => {
            "en" => { "process_measure_label" => "Counsel", "process_measure_description" => "Explain the pathway." },
            "es" => { "process_measure_label" => "Orientar", "process_measure_description" => "Explicar la vía." }
          }
        }
      },
      "protocol_process_measures_logic" => {
        "1" => {
          "protocol_process_measure_logic_id" => 1,
          "translations" => {
            "en" => { "protocol_process_measure_logic_description" => "When appropriate." },
            "es" => { "protocol_process_measure_logic_description" => "Cuando corresponda." }
          }
        }
      },
      "protocol_process_measures" => {
        "1" => {
          "protocol_process_measure_id" => 1,
          "protocol_id" => 1,
          "process_measure_id" => 1,
          "protocol_process_measure_logic_id" => 1
        }
      }
    }

    eras = generate(entities)
    protocol = eras.dig("indexes", "protocols", "1")
    measure = protocol.dig("eras_pathway", 0, "measures", 0)

    assert_equal "Counsel", measure.dig("translations", "en", "process_measure_label")
    assert_equal "Orientar", measure.dig("translations", "es", "process_measure_label")
    assert_equal "Cuando corresponda.", measure.dig("logic_translations", "es", "protocol_process_measure_logic_description")
    refute measure.key?("label")
    refute protocol.key?("approved")
    refute protocol.key?("reviewer_id")
  end

  def test_meetings_are_classified_in_their_iana_timezones_and_sessions_keep_resources
    entities = {
      "contributors" => {
        "5" => { "contributor_id" => 5, "display_name" => "A. Speaker", "institution_id" => [], "translations" => {} }
      },
      "resources" => {
        "7" => {
          "resource_id" => 7,
          "author_id" => [5],
          "institution_id" => [],
          "file_path" => "assets/resources/slides.pdf",
          "file_type" => "application/pdf",
          "translations" => { "en" => { "title" => "Session slides" } }
        },
        "8" => {
          "resource_id" => 8,
          "author_id" => [5],
          "institution_id" => [],
          "external_url" => "https://example.org/external-slides.pdf",
          "file_type" => "application/pdf",
          "translations" => { "en" => { "title" => "External session slides" } }
        }
      },
      "meetings" => {
        "1" => {
          "meeting_id" => 1,
          "datetime" => "2026-07-15 00:15",
          "timezone" => "America/Denver",
          "contributor_id" => [],
          "resource_id" => [],
          "translations" => { "en" => { "title" => "Denver meeting", "parent_meeting" => "Example congress" } }
        },
        "2" => {
          "meeting_id" => 2,
          "datetime" => "2026-07-15 14:00",
          "timezone" => "Asia/Tokyo",
          "contributor_id" => [],
          "resource_id" => [],
          "translations" => { "en" => { "title" => "Tokyo meeting", "parent_meeting" => nil } }
        }
      },
      "meeting_sessions" => {
        "1" => {
          "meeting_id" => 1,
          "sessions" => [
            {
              "session_id" => "m1-s01",
              "contributors" => [{ "contributor_id" => 5, "role" => "other" }],
              "resource_id" => [7, 8],
              "translations" => { "en" => { "title" => "Implementation", "details" => nil } }
            }
          ]
        }
      }
    }

    # 05:30 UTC is 23:30 on July 14 in Denver and 14:30 on July 15 in Tokyo.
    eras = generate(entities, build_time: Time.utc(2026, 7, 15, 5, 30, 0))
    denver = eras.dig("indexes", "meetings", "1")
    tokyo = eras.dig("indexes", "meetings", "2")

    assert_equal "future", denver["eras_timing"]
    assert_equal "past", tokyo["eras_timing"]
    assert_equal "Example congress", denver.dig("translations", "en", "parent_meeting")
    assert_equal Time.utc(2026, 7, 15, 6, 15, 0).to_i, denver["eras_starts_at_epoch"]
    assert_equal "Session slides", denver.dig("eras_sessions", 0, "eras_resources", 0, "translations", "en", "title")
    assert_equal "PDF", denver.dig("eras_sessions", 0, "eras_resources", 0, "eras_file_label")
    assert_equal "fa-solid fa-file-pdf", denver.dig("eras_sessions", 0, "eras_resources", 0, "eras_file_icon")
    assert_equal "pdf", denver.dig("eras_sessions", 0, "eras_resources", 0, "eras_file_kind")
    assert_equal "A. Speaker", denver.dig("eras_sessions", 0, "eras_resources", 0, "eras_attribution")
    assert_equal [7, 8], denver.fetch("eras_resources").map { |resource| resource.fetch("resource_id") }
    assert_equal "https://example.org/external-slides.pdf", denver.dig("eras_sessions", 0, "eras_resources", 1, "external_url")
    refute denver.dig("eras_sessions", 0, "eras_resources", 1).key?("file_path")
    assert_equal ["meeting_contributor"], denver.dig("eras_sessions", 0, "eras_contributors", 0, "eras_roles")
    assert_equal %w[1 2], eras.dig("published", "meetings").map { |meeting| meeting["eras_id"] }
  end

  def test_changed_layouts_parse_with_registered_scholar_tags
    %w[
      protocol.html protocol-compare.html protocols.html publications.html
      guidelines.html meeting.html meetings.html leadership.html
    ].each do |filename|
      path = File.expand_path("../_layouts/#{filename}", __dir__)
      source = File.read(path).sub(/\A---\n.*?\n---\n/m, "")
      Liquid::Template.parse(source, error_mode: :strict)
    end
  end

  def test_protocol_resources_distinguish_attachments_from_external_links
    source = File.read(File.expand_path("../_layouts/protocol.html", __dir__))
    section = source.match(/<section id="protocol-resources">.*?<\/section>/m).to_s
    site = Jekyll::Site.new(Jekyll.configuration("source" => @tmpdir, "baseurl" => "/preview", "eras_foundation" => { "enabled" => false }))
    output = Liquid::Template.parse(section, error_mode: :strict).render!(
      {
        "active_language" => "en",
        "translation" => { "protocol_resources" => "Resources", "attachment" => "Attachment", "download" => "Download" },
        "protocol" => {
          "eras_resources" => [
            { "file_path" => "assets/resources/algorithm.pdf", "translations" => { "en" => { "title" => "Care algorithm" } } },
            { "external_url" => "https://example.org/video", "translations" => { "en" => { "title" => "Education video" } } }
          ]
        }
      },
      registers: { site: site, page: {} }
    )

    assert_includes output, "Attachment · PDF"
    assert_includes output, 'href="/preview/assets/resources/algorithm.pdf"'
    assert_includes output, 'download aria-label="Download: Care algorithm"'
    assert_includes output, 'href="https://example.org/video" rel="external"'
    assert_equal 1, output.scan(/\sdownload\s/).length
  end

  def test_institutions_omit_empty_region_commas_and_layouts_avoid_review_placeholders
    institutions_source = File.read(File.expand_path("../_layouts/institutions.html", __dir__))
    section = institutions_source.match(/<section.*<\/section>/m).to_s
    site = Jekyll::Site.new(Jekyll.configuration("source" => @tmpdir, "eras_foundation" => { "enabled" => false }))
    output = Liquid::Template.parse(section, error_mode: :strict).render!(
      {
        "translation" => { "community" => "Community", "institution_directory" => "Institutions", "external_link" => "Website" },
        "institutions" => [
          { "eras_id" => "1", "name" => "Karolinska", "city" => "Stockholm", "region" => nil, "country" => "Sweden" },
          { "eras_id" => "2", "name" => "CHCO", "city" => "Aurora", "region" => "Colorado", "country" => "United States" },
          { "eras_id" => "3", "name" => "Global Org", "city" => nil, "region" => nil, "country" => nil }
        ]
      },
      registers: { site: site, page: {} }
    )

    assert_includes output, "<p>Stockholm, Sweden</p>"
    assert_includes output, "<p>Aurora, Colorado, United States</p>"
    refute_includes output, ", ,"
    refute_includes output, "<p></p>"

    home_source = File.read(File.expand_path("../_layouts/home.html", __dir__))
    assert_includes home_source, "translation.meetings_overview_notice"
    refute_includes home_source, "translation.no_meetings"

    %w[meeting.html protocol.html].each do |filename|
      refute_includes File.read(File.expand_path("../_layouts/#{filename}", __dir__)), "content_pending_review"
    end
  end

  def test_verify_build_accepts_same_origin_and_rejects_foreign_social_cards
    require "open3"
    require_relative "validation/fixture_repository"
    png = Object.new.extend(FixtureRepository).png_bytes(1200, 630)
    write("_site/assets/generated/social/en/home.png", png)
    write("_site/assets/generated/search-index-en.json", "[]\n")
    write("_site/assets/generated/contributor-institutions-map.svg", "<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>\n")
    write("_site/favicon.svg", "<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>\n")
    write("_site/manifest.webmanifest", "{}\n")
    write("_site/sitemap.xml", "<urlset></urlset>\n")
    html = <<~HTML
      <!doctype html><html lang="en"><head>
      <title>Home</title><meta name="description" content="Desc">
      <meta property="og:image" content="https://erassocietypeds.org/assets/generated/social/en/home.png">
      </head><body><a href="#main-content">Skip</a><main id="main-content"></main><footer class="site-footer"></footer></body></html>
    HTML
    write("_site/index.html", html)

    verify = File.expand_path("../scripts/verify_build.rb", __dir__)
    _out, err, status = Open3.capture3(RbConfig.ruby, verify, File.join(@tmpdir, "_site"), "https://erassocietypeds.org")
    assert status.success?, err

    write("_site/index.html", html.sub("https://erassocietypeds.org", "https://other.example"))
    _out, err, status = Open3.capture3(RbConfig.ruby, verify, File.join(@tmpdir, "_site"), "https://erassocietypeds.org")
    refute status.success?
    assert_includes err, "social preview image must be a local generated asset"
  end

  def test_scholar_query_interpolates_the_loop_citekey
    write("references.bib", <<~BIB)
      @article{A:B/2026+v1,
        title = {A pediatric ERAS paper},
        author = {Example, Author},
        journal = {Example Journal},
        year = {2026}
      }
      @article{paper2,
        title = {A citation that must not be rendered},
        author = {Second, Author},
        journal = {Another Journal},
        year = {2025}
      }
    BIB
    config = Jekyll.configuration(
      "source" => @tmpdir,
      "destination" => File.join(@tmpdir, "_site"),
      "scholar" => {
        "source" => @tmpdir,
        "bibliography" => "references.bib",
        "style" => "apa"
      }
    )
    site = Jekyll::Site.new(config)
    template = Liquid::Template.parse(<<~LIQUID)
      {% assign publication_reference_key = "A:B/2026+v1" %}
      {% bibliography --query @*[key={{publication_reference_key}}] %}
    LIQUID
    output = template.render!(
      {},
      registers: { site: site, page: { "path" => "index.md" } }
    )

    assert_includes output, "A pediatric ERAS paper"
    assert_includes output, "Example"
    refute_includes output, "A citation that must not be rendered"
  end

  def test_publication_anchor_encodes_the_exact_citekey_without_slug_collisions
    publications = {
      "A:B" => { "publication_id" => "A:B", "rank" => 1, "publication_type" => "other" },
      "A-B" => { "publication_id" => "A-B", "rank" => 2, "publication_type" => "other" }
    }
    eras = generate({ "publications" => publications })
    colon = eras.dig("indexes", "publications", "A:B")
    dash = eras.dig("indexes", "publications", "A-B")

    assert_equal "publication-413a42", colon["eras_anchor_id"]
    assert_equal "/publications/#publication-413a42", colon["eras_url"]
    assert_equal "publication-412d42", dash["eras_anchor_id"]
    refute_equal colon["eras_anchor_id"], dash["eras_anchor_id"]
  end

  def test_leadership_uses_the_validated_build_date_boundaries_and_deterministic_order
    entities = {
      "contributors" => {
        "1" => {
          "contributor_id" => 1,
          "display_name" => "Current Leader",
          "institution_id" => [],
          "translations" => { "en" => { "specialty" => "Pediatric surgery" } }
        }
      },
      "leader_history" => {
        "1" => leadership_assignment(1, position_order: 2, term_order: 1, starts: "2024-01-01", ending: nil),
        "2" => leadership_assignment(2, position_order: 1, term_order: 2, starts: "2025-01-01", ending: "2026-07-15"),
        "3" => leadership_assignment(3, position_order: 1, term_order: 3, starts: "2020-01-01", ending: "2021-12-31"),
        "4" => leadership_assignment(4, position_order: 2, term_order: 2, starts: "2022-01-01", ending: "2023-12-31"),
        "5" => leadership_assignment(5, position_order: 1, term_order: 1, starts: "2026-07-16", ending: nil)
      }
    }

    eras = generate(entities, build_date: Date.new(2026, 7, 15))
    assignments = eras.dig("published", "leader_history")

    assert_equal %w[2 1 4 3], assignments.map { |assignment| assignment["eras_id"] }
    assert_equal %w[current current past past], assignments.map { |assignment| assignment["eras_state"] }
    assert_equal "future", eras.dig("indexes", "leader_history", "5", "eras_state")
    assert_equal "Current Leader", assignments.first.dig("eras_contributor", "display_name")

    past_terms = eras.dig("published", "past_leadership_terms")
    assert_equal %w[2022–2023 2020–2021], past_terms.map { |term| term["year_span"] }
    assert_equal [true, false], past_terms.map { |term| term["is_most_recent"] }
    assert_equal [false, true], past_terms.map { |term| term["is_founding"] }
  end

  def leadership_assignment(id, position_order:, term_order:, starts:, ending:)
    {
      "leader_history_id" => id,
      "leader_id" => 1,
      "position" => "Office #{id}",
      "position_order" => position_order,
      "term_order" => term_order,
      "term_start" => starts,
      "term_end" => ending
    }
  end
end
