# frozen_string_literal: true

require_relative "../test_helper"
require_relative "fixture_repository"

class FoundationTest < Minitest::Test
  include FixtureRepository

  def test_complete_repository_builds_deterministic_approved_indexes
    build_complete_repository
    result = validate!

    assert_equal ErasSite::Schema::ENTITIES.map(&:key), result.approved_indexes.keys
    assert_equal ErasSite::Schema::ENTITIES.map(&:key), result.published_indexes.keys
    assert_equal ErasSite::Schema::ENTITIES.map(&:key), result.withheld_approved_records.keys
    assert_equal %w[1 2], result.approved_indexes.fetch("contributors").keys
    assert_equal %w[1 2], result.published_indexes.fetch("contributors").keys
    refute result.approved_indexes.fetch("contributors").key?("3")
    assert result.approved_indexes.frozen?
    assert result.published_indexes.frozen?
    assert result.withheld_approved_records.frozen?
    assert result.withheld_approved_records.values.all?(&:empty?)
    assert result.approved_indexes.fetch("protocols").fetch("1").frozen?
    assert_equal ["paper1"], result.bibliography_citekeys
  end

  def test_reverse_index_uses_exhaustive_sources_fixed_order_and_active_leader_suppression
    build_complete_repository
    relationships = validate!.contributor_relationships

    assert_equal ["reviewer"], relationships.fetch("1").fetch("role_keys")
    expected = %w[leader champion author speaker chair meeting_contributor]
    assert_equal expected, relationships.fetch("2").fetch("role_keys")
    refute_includes relationships.fetch("2").fetch("role_keys"), "past_leader"
    assert relationships.fetch("2").fetch("role_sources").key?("past_leader")
    assert_equal 2, relationships.fetch("2").dig("role_sources", "champion").length

    speaker = relationships.fetch("2").dig("role_sources", "speaker", 0)
    assert_equal "meeting_session", speaker.fetch("source_type")
    assert_equal "1", speaker.fetch("meeting_id")
    assert_equal "m1-s01", speaker.fetch("session_id")
    assert_equal "speaker", speaker.fetch("declared_role")

    # Reviewer relationships on contributor, institution, leadership, process
    # measure, logic, and join records are deliberately excluded.
    assert_equal 6, relationships.fetch("1").dig("role_sources", "reviewer").length
  end

  def test_unapproved_authoritative_records_do_not_emit_roles
    build_complete_repository
    result = validate!
    author_sources = result.contributor_relationships.fetch("1").dig("role_sources", "author")
    assert_nil author_sources
  end

  def test_build_date_drives_leadership_state
    build_complete_repository
    relationships = validate!(build_time: Date.new(2022, 6, 1)).contributor_relationships
    assert_equal ["past_leader", "champion", "author", "speaker", "chair", "meeting_contributor"],
                 relationships.fetch("2").fetch("role_keys")
  end

  def test_build_timestamp_is_interpreted_in_the_configured_site_timezone
    build_complete_repository
    result = validate!(build_time: Time.utc(2026, 1, 1, 6, 30))

    assert_equal Date.new(2025, 12, 31), result.build_date
  end

  def test_invalid_configured_site_timezone_fails
    build_complete_repository
    config = { "languages" => ["en"], "timezone" => "America/Definitely_Not_A_Zone" }

    assert_validation_error(/timezone .* does not resolve to a known IANA timezone/) do
      validate!(config: config, build_time: Time.utc(2026, 1, 1))
    end
  end

  def test_missing_foreign_key_fails
    build_complete_repository
    path = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    File.write(path, File.read(path).sub("institution_id:\n  - 1", "institution_id:\n  - 999"))
    assert_validation_error(/references missing institutions ID 999/) { validate! }
  end

  def test_approved_record_with_unapproved_dependency_is_withheld_with_its_cascade
    build_complete_repository
    path = File.join(@tmpdir, "_data/resources/resource-1.yml")
    File.write(path, File.read(path).sub("author_id:\n  - 2", "author_id:\n  - 3"))

    result = validate!

    assert result.approved_indexes.fetch("resources").key?("1")
    refute result.published_indexes.fetch("resources").key?("1")
    refute result.published_indexes.fetch("guidelines").key?("1")
    refute result.published_indexes.fetch("meetings").key?("1")
    refute result.published_indexes.fetch("meeting_sessions").key?("1")
    refute result.published_indexes.fetch("protocols").key?("1")
    refute result.published_indexes.fetch("protocol_process_measures").key?("1")
    refute result.liquid_payload.fetch("entities").fetch("protocols").key?("1")
    refute result.entity_page_publishable?("protocol_id" => 1)
    refute result.entity_page_publishable?("meeting_id" => 1)

    resource = result.withheld_approved_records.dig("resources", "1")
    assert_equal "_data/resources/resource-1.yml", resource.fetch("path")
    assert_equal(
      [
        {
          "field" => "author_id",
          "target_type" => "contributors",
          "target_id" => 3,
          "reason" => "not_approved"
        }
      ],
      resource.fetch("dependencies")
    )
    join_dependency = result.withheld_approved_records
                            .dig("protocol_process_measures", "1", "dependencies")
                            .find { |dependency| dependency.fetch("target_type") == "protocols" }
    assert_equal "dependency_withheld", join_dependency.fetch("reason")
    assert result.withheld_approved_records.dig("resources", "1").frozen?
  end

  def test_unapproved_reviewer_is_an_existing_nonpublic_reference
    build_complete_repository
    reviewer = File.join(@tmpdir, "_data/contributors/contributor-1.yml")
    File.write(
      reviewer,
      File.read(reviewer).sub(
        "approved: \"APPROVED\"\nreviewer_id: 1\nreview_date: \"2026-07-15\"",
        "approved: \"NOT APPROVED\"\nreviewer_id: null\nreview_date: null"
      )
    )

    result = validate!

    refute result.approved_indexes.fetch("contributors").key?("1")
    assert result.published_indexes.fetch("protocols").key?("1")
    assert result.published_indexes.fetch("resources").key?("1")
    assert result.withheld_approved_records.values.all?(&:empty?)
    refute result.contributor_relationships.key?("1")
  end

  def test_reviewer_id_must_still_resolve
    build_complete_repository
    path = File.join(@tmpdir, "_data/process_measures/process-measure-1.yml")
    File.write(path, File.read(path).sub("reviewer_id: 1", "reviewer_id: 999"))

    assert_validation_error(/reviewer_id references missing contributors ID 999/) { validate! }
  end

  def test_approved_join_publishes_automatically_after_its_parent_is_approved
    build_complete_repository
    protocol = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    original = File.read(protocol)
    File.write(
      protocol,
      original.sub(
        "approved: \"APPROVED\"\nreviewer_id: 1\nreview_date: \"2026-07-15\"",
        "approved: \"NOT APPROVED\"\nreviewer_id: null\nreview_date: null"
      )
    )

    pending = validate!
    assert pending.approved_indexes.fetch("protocol_process_measures").key?("1")
    refute pending.published_indexes.fetch("protocol_process_measures").key?("1")
    dependency = pending.withheld_approved_records
                        .dig("protocol_process_measures", "1", "dependencies", 0)
    assert_equal(
      {
        "field" => "protocol_id",
        "target_type" => "protocols",
        "target_id" => 1,
        "reason" => "not_approved"
      },
      dependency
    )

    File.write(protocol, original)
    published = validate!
    assert published.published_indexes.fetch("protocol_process_measures").key?("1")
    refute published.withheld_approved_records.fetch("protocol_process_measures").key?("1")
  end

  def test_invalid_approval_metadata_fails
    build_complete_repository
    path = File.join(@tmpdir, "_data/guidelines/guideline-2.yml")
    File.write(path, File.read(path).sub("reviewer_id: null", "reviewer_id: 1"))
    assert_validation_error(/reviewer_id must be null while NOT APPROVED/) { validate! }
  end

  def test_controlled_values_and_dates_fail_closed
    build_complete_repository
    path = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    changed = File.read(path).sub("assignment_model: opt-out", "assignment_model: implied")
                             .sub('start_date: "2024-01-01"', 'start_date: "2024-02-31"')
    File.write(path, changed)
    error = assert_validation_error(/assignment_model must be one of/) { validate! }
    assert_match(/not a valid calendar date/, error.message)
  end

  def test_duplicate_session_relationship_tuple_fails
    build_complete_repository
    path = File.join(@tmpdir, "_data/meeting_sessions/meeting-1.yml")
    changed = File.read(path).sub("role: chair", "role: speaker")
    File.write(path, changed)
    assert_validation_error(/duplicate \(session_id, contributor_id, role\)/) { validate! }
  end

  def test_exact_gitkeep_is_allowed_as_the_only_canonical_directory_entry
    build_complete_repository
    FileUtils.rm(File.join(@tmpdir, "_data/publications/paper1.yml"))
    write("_data/publications/.gitkeep", "")
    validate!
  end

  def test_gitkeep_is_rejected_alongside_canonical_records
    build_complete_repository
    write("_data/protocols/.gitkeep", "")

    assert_validation_error(/\.gitkeep is allowed only as the sole regular non-symlink entry/) { validate! }
  end

  def test_every_other_canonical_directory_sentinel_is_rejected
    build_complete_repository
    write("_data/protocols/README.md", "not allowed\n")
    assert_validation_error(/unsupported canonical-directory entry/) { validate! }
  end

  def test_top_level_repository_notices_are_not_treated_as_routes
    build_complete_repository
    write("THIRD_PARTY_NOTICES.md", "# Notices\n")
    validate!

    write("ORDINARY.md", "# This should be a route\n")
    assert_validation_error(/must begin on byte one/) { validate! }
  end
end
