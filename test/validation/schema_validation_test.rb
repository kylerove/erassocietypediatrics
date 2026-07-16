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

  def test_approved_translation_required_values_cannot_be_blank
    build_complete_repository
    path = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    File.write(path, File.read(path).sub("description: A source institution perioperative pathway.", 'description: ""'))
    assert_validation_error(/approved protocols requires nonblank translations\.en\.description/) { validate! }
  end

  def test_invalid_iana_timezone_fails
    build_complete_repository
    path = File.join(@tmpdir, "_data/meetings/meeting-1.yml")
    File.write(path, File.read(path).sub("America/Denver", "America/Definitely_Not_A_Zone"))
    assert_validation_error(/does not resolve to a known IANA timezone/) { validate! }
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
