# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"

require "jekyll"
require_relative "../_plugins/generate-contributor-institution-map"

class ContributorInstitutionMapTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  SCRIPT = File.join(ROOT, "_r", "generate-contributor-institution-map.R")
  LOCKFILE = File.join(ROOT, "renv.lock")
  RSCRIPT = ENV.fetch("RSCRIPT", "Rscript")
  CommandResult = Struct.new(:stdout, :stderr, :status, :output_path, keyword_init: true)

  def setup
    @temporary_root = Dir.mktmpdir("eras-map-test-")
  end

  def teardown
    FileUtils.remove_entry(@temporary_root) if File.exist?(@temporary_root)
  end

  def test_dependency_lock_pins_exact_r_and_yaml_versions
    lock = JSON.parse(File.read(LOCKFILE, encoding: "UTF-8"))

    assert_equal "4.6.2", lock.dig("R", "Version")
    assert_equal "2.3.12", lock.dig("Packages", "yaml", "Version")
    assert_equal "CRAN", lock.dig("Packages", "yaml", "Repository")
  end

  def test_accepts_sole_gitkeep_sentinels_in_empty_canonical_directories
    fixture = create_fixture("gitkeep-empty")
    FileUtils.touch(File.join(fixture[:contributors], ".gitkeep"))
    FileUtils.touch(File.join(fixture[:institutions], ".gitkeep"))

    result = run_map(fixture)

    assert_success result
    assert_empty marker_ids(result.output_path)
  end

  def test_rejects_gitkeep_once_an_entity_exists
    fixture = valid_fixture("gitkeep-with-entity")
    FileUtils.touch(File.join(fixture[:contributors], ".gitkeep"))

    result = run_map(fixture)

    refute result.status.success?
    assert_match(/unsupported entry `.gitkeep`/, result.stderr)
  end

  def test_rejects_every_other_directory_sentinel
    fixture = create_fixture("wrong-sentinel")
    FileUtils.touch(File.join(fixture[:contributors], ".keep"))
    FileUtils.touch(File.join(fixture[:institutions], ".gitkeep"))

    result = run_map(fixture)

    refute result.status.success?
    assert_match(/unsupported entry `.keep`/, result.stderr)
  end

  def test_preserves_first_occurrence_institution_order
    fixture = create_fixture("first-occurrence-order")
    write_contributor(fixture[:contributors], 1, [20, 10])
    write_contributor(fixture[:contributors], 2, [30, 20])
    write_institution(fixture[:institutions], 10, name: "Ten", latitude: "10", longitude: "10")
    write_institution(fixture[:institutions], 20, name: "Twenty", latitude: "20", longitude: "20")
    write_institution(fixture[:institutions], 30, name: "Thirty", latitude: "30", longitude: "30")

    result = run_map(fixture)

    assert_success result
    assert_equal %w[20 10 30], marker_ids(result.output_path)
  end

  def test_includes_all_approved_institutions_even_without_a_current_contributor_link
    fixture = create_fixture("all-approved-institutions")
    write_contributor(fixture[:contributors], 1, [2])
    write_institution(fixture[:institutions], 1, name: "Standalone Approved", latitude: "40.7608", longitude: "-111.8911")
    write_institution(fixture[:institutions], 2, name: "Linked Approved", latitude: "39.7294", longitude: "-104.8319")
    write_institution(fixture[:institutions], 3, name: "Unapproved", latitude: "37.5538", longitude: "-77.4603", approved: "NOT APPROVED")

    result = run_map(fixture)

    assert_success result
    assert_equal %w[2 1], marker_ids(result.output_path)
  end

  def test_unapproved_contributors_do_not_create_or_require_map_relationships
    fixture = create_fixture("unapproved-contributor")
    write_contributor(fixture[:contributors], 1, [1])
    write_contributor(fixture[:contributors], 2, [999], approved: "NOT APPROVED")
    write_institution(fixture[:institutions], 1, name: "Included", latitude: "1", longitude: "1")

    result = run_map(fixture)

    assert_success result
    assert_equal ["1"], marker_ids(result.output_path)
  end

  def test_rejects_a_missing_institution_referenced_by_an_approved_contributor
    fixture = create_fixture("missing-institution")
    write_contributor(fixture[:contributors], 1, [999])

    result = run_map(fixture)

    refute result.status.success?
    assert_match(/reference missing institution_id value\(s\): 999/, result.stderr)
  end

  def test_omits_and_warns_for_an_approved_contributor_with_an_unapproved_institution
    fixture = create_fixture("unapproved-institution")
    write_contributor(fixture[:contributors], 1, [1])
    write_institution(
      fixture[:institutions],
      1,
      name: "Unavailable",
      latitude: "1",
      longitude: "1",
      approved: "NOT APPROVED"
    )

    result = run_map(fixture)

    assert_success result
    assert_empty marker_ids(result.output_path)
    assert_match(
      /omitting approved contributor record\(s\) with unapproved institution dependencies: 1 \(institution_id 1\)/,
      result.stderr
    )
  end

  def test_withholds_the_entire_contributor_but_keeps_independently_represented_institutions
    fixture = create_fixture("dependency-complete-contributors")
    write_contributor(fixture[:contributors], 1, [1, 2])
    write_contributor(fixture[:contributors], 2, [1])
    write_institution(fixture[:institutions], 1, name: "Mapped", latitude: "1", longitude: "1")
    write_institution(
      fixture[:institutions],
      2,
      name: "Unavailable",
      latitude: "2",
      longitude: "2",
      approved: "NOT APPROVED"
    )

    result = run_map(fixture)

    assert_success result
    assert_equal ["1"], marker_ids(result.output_path)
    assert_match(/1 \(institution_id 2\)/, result.stderr)
  end

  def test_omits_and_warns_for_a_represented_institution_without_coordinates
    fixture = create_fixture("missing-coordinates")
    write_contributor(fixture[:contributors], 1, [1, 2])
    write_institution(fixture[:institutions], 1, name: "Mapped", latitude: "1", longitude: "1")
    write_institution(fixture[:institutions], 2, name: "Not mapped", latitude: nil, longitude: nil)

    result = run_map(fixture)

    assert_success result
    assert_equal ["1"], marker_ids(result.output_path)
    assert_match(/omitting approved represented institution record\(s\) with no coordinates: 2/, result.stderr)
  end

  def test_rejects_an_incomplete_coordinate_pair
    fixture = create_fixture("incomplete-coordinates")
    write_contributor(fixture[:contributors], 1, [1])
    write_institution(fixture[:institutions], 1, name: "Incomplete", latitude: "1", longitude: nil)

    result = run_map(fixture)

    refute result.status.success?
    assert_match(/must provide both latitude and longitude/, result.stderr)
  end

  def test_rejects_out_of_range_coordinates
    fixture = create_fixture("out-of-range")
    write_contributor(fixture[:contributors], 1, [1])
    write_institution(fixture[:institutions], 1, name: "Out of range", latitude: "91", longitude: "1")

    result = run_map(fixture)

    refute result.status.success?
    assert_match(/latitude is outside -90\.\.90: 1/, result.stderr)
  end

  def test_quoted_and_block_scalar_yaml_content_does_not_trigger_token_rejection
    fixture = create_fixture("safe-yaml-syntax")
    write_contributor(fixture[:contributors], 1, [1])
    write_raw(
      File.join(fixture[:institutions], "institution-1.yml"),
      <<~YAML
        institution_id: 1
        name: |-
          Research & Innovation ! Center * literal
        latitude: "1"
        longitude: "1"
        approved: "APPROVED"
      YAML
    )

    result = run_map(fixture)

    assert_success result
    assert_match(%r{<title>Research &amp; Innovation ! Center \* literal</title>}, File.read(result.output_path))
  end

  def test_generation_is_byte_for_byte_deterministic
    fixture = create_fixture("determinism")
    write_contributor(fixture[:contributors], 1, [2, 1])
    write_institution(fixture[:institutions], 1, name: "One", latitude: "1.125", longitude: "-1.125")
    write_institution(fixture[:institutions], 2, name: "Two", latitude: "2.5", longitude: "-2.5")

    first = run_map(fixture, output_name: "first.svg")
    second = run_map(fixture, output_name: "second.svg")

    assert_success first
    assert_success second
    first_bytes = File.binread(first.output_path)
    second_bytes = File.binread(second.output_path)
    assert_equal first_bytes, second_bytes
    assert_equal Digest::SHA256.hexdigest(first_bytes), Digest::SHA256.hexdigest(second_bytes)
  end

  def test_jekyll_emits_a_destination_only_page_without_using_a_shell
    source = File.join(@temporary_root, "source with spaces;not-a-command")
    destination = File.join(@temporary_root, "built site")
    fixture = create_fixture_at(source)
    FileUtils.mkdir_p(File.join(source, "_r"))
    FileUtils.cp(SCRIPT, File.join(source, "_r", File.basename(SCRIPT)))
    write_contributor(fixture[:contributors], 1, [1])
    write_institution(fixture[:institutions], 1, name: "Mapped", latitude: "1", longitude: "1")

    configuration = Jekyll.configuration(
      "source" => source,
      "destination" => destination,
      "plugins" => [],
      "quiet" => true,
      "disable_disk_cache" => true
    )
    site = Jekyll::Site.new(configuration)
    site.process

    built_map = File.join(destination, "assets", "generated", "contributor-institutions-map.svg")
    source_map = File.join(source, "assets", "generated", "contributor-institutions-map.svg")
    assert File.file?(built_map), "expected Jekyll to write the generated map to its destination"
    refute File.exist?(source_map), "generated map must never be written into the source tree"
    assert_match(/data-institution-id="1"/, File.read(built_map, encoding: "UTF-8"))

    generated_page = site.pages.find do |page|
      page.url == "/assets/generated/contributor-institutions-map.svg"
    end
    assert_instance_of Jekyll::PageWithoutAFile, generated_page
    assert_equal false, generated_page.data["render_with_liquid"]
  end

  {
    "yaml_directive" => [
      "%YAML 1.2\n---\ncontributor_id: 1\ninstitution_id: [1]\napproved: \"APPROVED\"\n",
      /uses a YAML directive/
    ],
    "anchor" => [
      "contributor_id: &identifier 1\ninstitution_id:\n  - 1\napproved: \"APPROVED\"\n",
      /uses a YAML anchor/
    ],
    "alias" => [
      "contributor_id: *identifier\ninstitution_id:\n  - 1\napproved: \"APPROVED\"\n",
      /uses a YAML alias/
    ],
    "merge_key" => [
      "<<: {contributor_id: 1}\ninstitution_id:\n  - 1\napproved: \"APPROVED\"\n",
      /uses a YAML merge key/
    ],
    "explicit_tag" => [
      "contributor_id: !str 1\ninstitution_id:\n  - 1\napproved: \"APPROVED\"\n",
      /uses a YAML tag/
    ],
    "additional_document" => [
      "contributor_id: 1\ninstitution_id:\n  - 1\napproved: \"APPROVED\"\n---\ncontributor_id: 2\n",
      /starts an additional YAML document/
    ],
    "duplicate_key" => [
      "contributor_id: 1\ncontributor_id: 2\ninstitution_id:\n  - 1\napproved: \"APPROVED\"\n",
      /[Dd]uplicate (?:map key|field names)/
    ]
  }.each do |label, (source, message)|
    define_method("test_rejects_#{label}") do
      fixture = create_fixture("reject-#{label}")
      write_raw(File.join(fixture[:contributors], "contributor-1.yml"), source)
      write_institution(fixture[:institutions], 1, name: "Institution", latitude: "1", longitude: "1")

      result = run_map(fixture)

      refute result.status.success?
      assert_match message, result.stderr
    end
  end

  private

  def create_fixture(name)
    create_fixture_at(File.join(@temporary_root, name))
  end

  def create_fixture_at(root)
    contributors = File.join(root, "_data", "contributors")
    institutions = File.join(root, "_data", "institutions")
    FileUtils.mkdir_p(contributors)
    FileUtils.mkdir_p(institutions)
    { root: root, contributors: contributors, institutions: institutions }
  end

  def valid_fixture(name)
    fixture = create_fixture(name)
    write_contributor(fixture[:contributors], 1, [1])
    write_institution(fixture[:institutions], 1, name: "Institution", latitude: "1", longitude: "1")
    fixture
  end

  def write_contributor(directory, id, institution_ids, approved: "APPROVED")
    relationships = institution_ids.map { |institution_id| "  - #{institution_id}" }.join("\n")
    write_raw(
      File.join(directory, "contributor-#{id}.yml"),
      <<~YAML
        contributor_id: #{id}
        institution_id:
        #{relationships}
        approved: #{approved.to_json}
      YAML
    )
  end

  def write_institution(directory, id, name:, latitude:, longitude:, approved: "APPROVED")
    write_raw(
      File.join(directory, "institution-#{id}.yml"),
      <<~YAML
        institution_id: #{id}
        name: #{name.to_json}
        latitude: #{yaml_scalar(latitude)}
        longitude: #{yaml_scalar(longitude)}
        approved: #{approved.to_json}
      YAML
    )
  end

  def yaml_scalar(value)
    value.nil? ? "null" : value.to_json
  end

  def write_raw(path, content)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content, mode: "w:UTF-8")
  end

  def run_map(fixture, output_name: "map.svg")
    output_path = File.join(fixture[:root], "output", output_name)
    command = [
      RSCRIPT,
      SCRIPT,
      "--contributors", fixture[:contributors],
      "--institutions", fixture[:institutions],
      "--output", output_path
    ]
    stdout, stderr, status = Open3.capture3(*command, chdir: ROOT)
    CommandResult.new(
      stdout: stdout,
      stderr: stderr,
      status: status,
      output_path: output_path
    )
  end

  def marker_ids(output_path)
    File.read(output_path, encoding: "UTF-8").scan(/data-institution-id="([^"]+)"/).flatten
  end

  def assert_success(result)
    assert result.status.success?, <<~MESSAGE
      map generation failed
      stdout: #{result.stdout}
      stderr: #{result.stderr}
    MESSAGE
  end
end
