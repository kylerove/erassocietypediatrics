# frozen_string_literal: true

require_relative "test_helper"
require "csv"
require "digest"
require "open3"
require "yaml"

class LurieIntakeTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def test_original_files_resolve_to_byte_identical_draft_attachments
    rows = CSV.read(File.join(ROOT, "docs/intake/lurie-2026-10-20/attachments.csv"), headers: true)
    assert_equal 24, rows.length
    assert_equal 22, rows.map { |row| row["resource_id"] }.uniq.length
    assert_equal 2, rows.count { |row| !row["duplicate_of"].nil? }
    refute File.exist?(File.join(ROOT, "_data/resources/resource-86.yml"))
    refute File.exist?(File.join(ROOT, "assets/resources/lurie/urology-chan-2021-implementation.pdf"))

    rows.each do |row|
      resource = YAML.load_file(File.join(ROOT, "_data/resources/resource-#{row['resource_id']}.yml"))
      assert_equal row["file_path"], resource.fetch("file_path")
      assert_equal row["mime_type"], resource.fetch("file_type")
      assert_equal [3], resource.fetch("institution_id")
      assert_equal "APPROVED", resource.fetch("approved")
      assert_equal row["sha256"], Digest::SHA256.file(File.join(ROOT, row["file_path"])).hexdigest
    end

    rows.select { |row| row["attachment_kind"] == "source archive" }.each do |archive|
      path = File.join(ROOT, archive["file_path"])
      listing, error, status = Open3.capture3("unzip", "-Z1", path)
      assert status.success?, error
      documents = listing.lines.map(&:chomp).reject { |name| name.end_with?("/") || name.start_with?("__MACOSX/") }
      refute_includes documents, "Urology ERAS/Chan2021JPUROL.pdf"
      expected = rows.select { |row| row["source_package"] == archive["original_name"] && row["attachment_kind"] != "source archive" }
      assert_equal documents.sort, expected.map { |row| row["original_name"] }.sort
      expected.each do |row|
        bytes, error, status = Open3.capture3("unzip", "-p", path, row["original_name"])
        assert status.success?, error
        assert_equal row["sha256"], Digest::SHA256.hexdigest(bytes)
      end
    end
  end

  def test_new_protocols_keep_lurie_scope_and_source_unknown_fields
    joins = Dir[File.join(ROOT, "_data/protocol_process_measures/*.yml")].map { |path| YAML.load_file(path) }
    [15, 16, 17].each do |id|
      protocol = YAML.load_file(File.join(ROOT, "_data/protocols/protocol-#{id}.yml"))
      assert_equal [3], protocol.fetch("institution_id")
      assert_equal "APPROVED", protocol.fetch("approved")
      assert_equal "opt-out", protocol.fetch("assignment_model")
      case id
      when 15
        assert_equal "2019-10-01", protocol.fetch("start_date")
        assert_nil protocol.fetch("last_revision_date")
      when 16
        assert_equal "2019-07-01", protocol.fetch("start_date")
        assert_equal "2024-12-30", protocol.fetch("last_revision_date")
      when 17
        assert_nil protocol.fetch("start_date")
        assert_equal "2025-07-03", protocol.fetch("last_revision_date")
      end
      linked = joins.select { |join| join["protocol_id"] == id }
      refute_empty linked
      assert linked.all? { |join| join["approved"] == "APPROVED" }
      # Removed duplicate draft measures 36..42 must not be referenced.
      assert_empty linked.map { |join| join["process_measure_id"] } & (36..42).to_a
    end
    p15_ids = joins.select { |join| join["protocol_id"] == 15 }.map { |join| join["process_measure_id"] }
    assert_empty([2, 4, 12, 13, 15, 28, 43, 44, 45] - p15_ids)
    refute_includes p15_ids, 32
    p16_ids = joins.select { |join| join["protocol_id"] == 16 }.map { |join| join["process_measure_id"] }
    assert_empty([43, 44, 46, 47, 48] - p16_ids)
    refute_includes p16_ids, 34
    p17_ids = joins.select { |join| join["protocol_id"] == 17 }.map { |join| join["process_measure_id"] }
    assert_empty([2, 5, 31, 43, 48, 50] - p17_ids)
    refute File.exist?(File.join(ROOT, "_data/process_measures/process-measure-49.yml"))
    assert_equal 75, joins.count { |join| [15, 16, 17].include?(join["protocol_id"]) }
  end
end
