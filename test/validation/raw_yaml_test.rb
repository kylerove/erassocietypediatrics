# frozen_string_literal: true

require_relative "../test_helper"

class RawYamlTest < Minitest::Test
  def parse(source, root: :mapping)
    ErasSite::RawYaml.parse(source, label: "fixture.yml", expected_root: root)
  end

  def test_valid_plain_yaml_loads
    value = parse("name: Example\nitems:\n  - one\n  - two\n")
    assert_equal({ "name" => "Example", "items" => %w[one two] }, value)
  end

  def test_literal_block_tokens_are_not_mistaken_for_yaml_features
    value = parse("details: |-\n  A * character, ! warning, and << prose are safe here.\n")
    assert_match(/\* character/, value.fetch("details"))
  end

  def test_duplicate_keys_are_rejected_before_hash_construction
    assert_validation_error(/duplicate mapping key `name`/) do
      parse("name: First\nname: Second\n")
    end
  end

  def test_nested_duplicate_keys_are_rejected
    assert_validation_error(/duplicate mapping key `title`/) do
      parse("translations:\n  en:\n    title: One\n    title: Two\n")
    end
  end

  def test_anchors_and_aliases_are_rejected
    error = assert_validation_error(/anchors are prohibited/) do
      parse("first: &shared value\nsecond: *shared\n")
    end
    assert_match(/aliases are prohibited/, error.message)
  end

  def test_merge_keys_are_rejected
    assert_validation_error(/merge keys are prohibited/) do
      parse("base: &base\n  one: 1\ncopy:\n  <<: *base\n")
    end
  end

  def test_explicit_and_custom_tags_are_rejected
    assert_validation_error(/tags are prohibited/) do
      parse("name: !!str Example\n")
    end
  end

  def test_multiple_documents_are_rejected
    assert_validation_error(/exactly one YAML document/) do
      parse("one: 1\n---\ntwo: 2\n")
    end
  end

  def test_directives_are_rejected
    assert_validation_error(/directives are prohibited/) do
      parse("%YAML 1.2\n---\none: 1\n")
    end
  end

  def test_sequence_root_is_rejected_for_entity_yaml
    assert_validation_error(/root must be a YAML mapping/) { parse("- one\n- two\n") }
  end

  def test_flow_style_sequences_are_rejected
    assert_validation_error(/flow-style YAML sequences are prohibited/) do
      parse("institution_id: [1, 2]\n")
    end
  end

  def test_crlf_is_rejected
    assert_validation_error(/must use LF line endings/) { parse("name: Example\r\n") }
  end

  def test_invalid_utf8_is_rejected
    source = "name: \xFF\n".dup.force_encoding(Encoding::BINARY)
    assert_validation_error(/valid UTF-8/) { parse(source) }
  end
end
