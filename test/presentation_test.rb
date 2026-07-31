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
