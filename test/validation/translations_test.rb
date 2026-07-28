# frozen_string_literal: true

require_relative "../test_helper"
require_relative "fixture_repository"

class TranslationsTest < Minitest::Test
  include FixtureRepository

  def test_ui_locales_require_exact_key_parity
    build_complete_repository
    write("_data/translations.yml", <<~YAML)
      - language: en
        home: Home
        references: References
      - language: es
        home: Inicio
        extra_label: Extra
    YAML
    config = { "languages" => %w[en es], "timezone" => "America/Denver" }
    error = assert_validation_error(/locale `es` is missing key.*references/) { validate!(config: config) }
    assert_match(/locale `es` has extra key.*extra_label/, error.message)
  end

  def test_ui_values_must_be_nonblank_plain_strings
    build_complete_repository
    write("_data/translations.yml", <<~YAML)
      - language: en
        home: ""
        unsafe: "{{ bad }}"
    YAML
    error = assert_validation_error(/interface value `home` must be a nonblank string/) { validate! }
    assert_match(/may not contain Liquid/, error.message)
  end

  def test_entity_translation_key_sets_are_exact
    build_complete_repository
    path = File.join(@tmpdir, "_data/guidelines/guideline-1.yml")
    File.write(path, File.read(path).sub("description: A test guideline description.\n", ""))
    assert_validation_error(/missing key.*description/) { validate! }
  end

  def test_meeting_parent_title_is_required_and_may_be_null
    build_complete_repository
    path = File.join(@tmpdir, "_data/meetings/meeting-1.yml")
    content = File.read(path)
    File.write(path, content.sub("    parent_meeting: Example annual congress\n", ""))
    assert_validation_error(/missing key.*parent_meeting/) { validate! }

    File.write(path, content.sub("parent_meeting: Example annual congress", "parent_meeting: null"))
    validate!
  end

  def test_entity_translation_siblings_preserve_null_state_and_array_shape
    build_complete_repository
    path = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    spanish = (<<~YAML).gsub(/^/, "  ")
        es:
          protocol_name: Urología sin reconstrucción
          protocol_specialty: Urología pediátrica
          included_procedures: []
          case_identification: Los casos se identifican en el calendario.
          description: Una vía perioperatoria.
          included_stakeholders:
            - Cirujanos
          audit_tools_resources: Extractos del registro.
          audit_people: Campeones clínicos.
          audit_reports: Informe trimestral.
          audit_frequency_timing: Revisión trimestral.
          barriers_continued_challenges: Identificación manual.
          solutions_implemented: Definiciones compartidas.
    YAML
    content = File.read(path).sub("approved: \"APPROVED\"", "#{spanish}approved: \"APPROVED\"")
    File.write(path, content)
    write("_data/translations.yml", <<~YAML)
      - language: en
        home: Home
      - language: es
        home: Inicio
    YAML
    config = { "languages" => %w[en es], "timezone" => "America/Denver" }
    assert_validation_error(/must preserve English array length/) { validate!(config: config) }
  end
end
