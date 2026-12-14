# frozen_string_literal: true

require_relative "../test_helper"
require_relative "fixture_repository"

class SchemaValidationTest < Minitest::Test
  include FixtureRepository

  def test_all_twelve_canonical_schema_directories_are_registered
    expected = %w[
      protocols protocol_process_measures process_measures
      protocol_process_measures_logic contributors leader_history institutions
      publications guidelines meetings meeting_sessions resources
    ]
    assert_equal expected, ErasSite::Schema::ENTITIES.map(&:key)
    assert_equal 12, ErasSite::Schema::BY_KEY.length
  end

  def test_source_unknown_resource_date_and_assignment_are_allowed_only_in_drafts
    build_complete_repository
    paths = %w[_data/resources/resource-1.yml _data/protocols/protocol-1.yml]
    paths.each do |relative|
      path = File.join(@tmpdir, relative)
      content = File.read(path)
                    .sub(/author_date: .+/, "author_date: null")
                    .sub(/assignment_model: .+/, "assignment_model: null")
                    .sub('approved: "APPROVED"', 'approved: "NOT APPROVED"')
                    .sub("reviewer_id: 1", "reviewer_id: null")
                    .sub('review_date: "2026-07-15"', "review_date: null")
      File.write(path, content)
    end
    validate!

    paths.each do |relative|
      path = File.join(@tmpdir, relative)
      content = File.read(path)
                    .sub('approved: "NOT APPROVED"', 'approved: "APPROVED"')
                    .sub("reviewer_id: null", "reviewer_id: 1")
                    .sub("review_date: null", 'review_date: "2026-07-15"')
      File.write(path, content)
    end
    error = assert_validation_error(/author_date must be a quoted YYYY-MM-DD string/) { validate! }
    assert_match(/assignment_model must be one of/, error.message)
  end

  def test_filename_id_mismatch_fails
    build_complete_repository
    path = File.join(@tmpdir, "_data/process_measures/process-measure-1.yml")
    File.write(path, File.read(path).sub("process_measure_id: 1", "process_measure_id: 9"))
    assert_validation_error(/process_measure_id must match filename ID 1/) { validate! }
  end

  def test_unknown_root_and_nested_keys_fail
    build_complete_repository
    protocol = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    File.write(protocol, File.read(protocol).sub("approved: \"APPROVED\"", "status: public\napproved: \"APPROVED\""))
    agenda = File.join(@tmpdir, "_data/meeting_sessions/meeting-1.yml")
    File.write(agenda, File.read(agenda).sub("session_type: presentation", "session_type: presentation\n    invented_order: 1"))
    error = assert_validation_error(/unknown root key.*status/) { validate! }
    assert_match(/unknown key.*invented_order/, error.message)
  end

  def test_approval_metadata_must_be_final_and_in_order
    build_complete_repository
    path = File.join(@tmpdir, "_data/resources/resource-1.yml")
    content = File.read(path).sub(
      "approved: \"APPROVED\"\nreviewer_id: 1\nreview_date: \"2026-07-15\"",
      "reviewer_id: 1\napproved: \"APPROVED\"\nreview_date: \"2026-07-15\""
    )
    File.write(path, content)
    assert_validation_error(/approval metadata must be the final adjacent keys/) { validate! }
  end

  def test_missing_bibliography_citekey_fails_without_requiring_publication_yaml_for_protocols
    build_complete_repository
    path = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    File.write(path, File.read(path).sub("- paper1", "- missingKey"))
    assert_validation_error(/publication_id citekey `missingKey` does not resolve/) { validate! }
  end

  def test_duplicate_doi_and_pmid_fail
    build_complete_repository
    first = File.read(File.join(@tmpdir, "_data/publications/paper1.yml"))
    second = first.sub("publication_id: paper1", "publication_id: paper2")
                  .sub("rank: 1", "rank: 2")
    write("_data/publications/paper2.yml", second)
    write("_references/references.bib", File.read(File.join(@tmpdir, "_references/references.bib")) + "\n@article{paper2, title={Two}}\n")
    error = assert_validation_error(/doi .* duplicates/) { validate! }
    assert_match(/pmid .* duplicates/, error.message)
  end

  def test_resource_and_image_paths_are_repository_relative_existing_files
    build_complete_repository
    path = File.join(@tmpdir, "_data/resources/resource-1.yml")
    File.write(path, File.read(path).sub("assets/resources/example.pdf", "/private/example.pdf"))
    error = assert_validation_error(/contains an unsafe or absolute path/) { validate! }
    assert_match(/must be under assets\/resources\//, error.message)
  end

  def test_resource_may_use_an_external_url_instead_of_a_local_file
    build_complete_repository
    path = File.join(@tmpdir, "_data/resources/resource-1.yml")
    File.write(
      path,
      File.read(path).sub(
        "file_path: assets/resources/example.pdf",
        "external_url: https://example.org/session-slides.pdf"
      )
    )

    validate!
  end

  def test_resource_requires_exactly_one_local_file_or_external_url
    build_complete_repository
    path = File.join(@tmpdir, "_data/resources/resource-1.yml")
    File.write(
      path,
      File.read(path).sub(
        "file_path: assets/resources/example.pdf",
        "file_path: assets/resources/example.pdf\nexternal_url: https://example.org/session-slides.pdf"
      )
    )
    assert_validation_error(/may define only one of file_path or external_url/) { validate! }

    File.write(path, File.read(path).sub(/file_path:.*\nexternal_url:.*\n/, ""))
    assert_validation_error(/requires exactly one of file_path or external_url/) { validate! }
  end

  def test_approved_translation_required_values_cannot_be_blank
    build_complete_repository
    path = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    File.write(path, File.read(path).sub("description: A source institution perioperative pathway.", 'description: ""'))
    assert_validation_error(/approved protocols requires nonblank translations\.en\.description/) { validate! }
  end

  def test_protocol_dates_and_optional_narratives_validation_for_draft_and_approved
    build_complete_repository
    protocol = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    content = File.read(protocol)
                  .sub("start_date: \"2024-01-01\"\nlast_revision_date: \"2026-03-31\"", "start_date: null\nlast_revision_date: null")
                  .sub("barriers_continued_challenges: Manual case identification.\n    solutions_implemented: Shared schedule definitions.", "barriers_continued_challenges: null\n    solutions_implemented: null")
    File.write(protocol, content)
    validate!

    File.write(protocol, File.read(protocol).sub("start_date: null", 'start_date: "not-a-date"'))
    assert_validation_error(/start_date must be a quoted YYYY-MM-DD string/) { validate! }

    File.write(
      protocol,
      File.read(protocol)
          .sub('start_date: "not-a-date"', 'start_date: "2024-01-01"')
          .sub("last_revision_date: null", 'last_revision_date: "not-a-date"')
    )
    assert_validation_error(/last_revision_date must be a quoted YYYY-MM-DD string/) { validate! }
  end

  def test_invalid_iana_timezone_fails
    build_complete_repository
    path = File.join(@tmpdir, "_data/meetings/meeting-1.yml")
    File.write(path, File.read(path).sub("America/Denver", "America/Definitely_Not_A_Zone"))
    assert_validation_error(/does not resolve to a known IANA timezone/) { validate! }
  end

  def test_meeting_source_unknown_fields_may_be_null_only_while_not_approved
    build_complete_repository
    meeting = File.join(@tmpdir, "_data/meetings/meeting-1.yml")
    content = File.read(meeting)
                  .sub(
                    "location: Congress venue\ncity: Denver\nregion: Colorado\ncountry: United States\ndatetime: \"2026-09-17 09:00\"\ntimezone: America/Denver",
                    "location: null\ncity: null\nregion: null\ncountry: null\ndatetime: null\ntimezone: null"
                  )
                  .sub(
                    "approved: \"APPROVED\"\nreviewer_id: 1\nreview_date: \"2026-07-15\"",
                    "approved: \"NOT APPROVED\"\nreviewer_id: null\nreview_date: null"
                  )
    File.write(meeting, content)

    agenda = File.join(@tmpdir, "_data/meeting_sessions/meeting-1.yml")
    File.write(
      agenda,
      File.read(agenda).sub(
        "approved: \"APPROVED\"\nreviewer_id: 1\nreview_date: \"2026-07-15\"",
        "approved: \"NOT APPROVED\"\nreviewer_id: null\nreview_date: null"
      )
    )
    validate!

    File.write(
      meeting,
      File.read(meeting).sub(
        "approved: \"NOT APPROVED\"\nreviewer_id: null\nreview_date: null",
        "approved: \"APPROVED\"\nreviewer_id: 1\nreview_date: \"2026-07-15\""
      )
    )
    error = assert_validation_error(/location must be a string/) { validate! }
    assert_match(/city must be a string/, error.message)
    assert_match(/country must be a string/, error.message)
    assert_match(/datetime must be a quoted YYYY-MM-DD HH:MM string/, error.message)
    assert_match(/timezone must be a string/, error.message)
  end

  def test_session_translation_rejects_unconfigured_locale_and_liquid
    build_complete_repository
    path = File.join(@tmpdir, "_data/meeting_sessions/meeting-1.yml")
    content = File.read(path).sub(
      "details: A source-faithful agenda detail.",
      "details: A source-faithful agenda detail.\n      es:\n        title: Título\n        details: \"{% include unsafe.html %}\""
    )
    File.write(path, content)
    error = assert_validation_error(/unconfigured locale.*es/) { validate! }
    assert_match(/may not contain Liquid/, error.message)
  end

  def test_guideline_publication_id_and_protocol_measure_optional_fields_may_be_omitted
    build_complete_repository
    guideline = File.join(@tmpdir, "_data/guidelines/guideline-2.yml")
    File.write(guideline, File.read(guideline).sub("publication_id: null\n", ""))
    join = File.join(@tmpdir, "_data/protocol_process_measures/protocol-process-measure-1.yml")
    content = File.read(join).sub("protocol_process_measure_letter: a\n", "")
                             .sub("protocol_process_measure_logic_id: 1\n", "")
    File.write(join, content)
    validate!
  end
end
