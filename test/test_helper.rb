# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require_relative "../lib/eras_site/foundation"

module ValidationTestSupport
  def setup
    @tmpdir = Dir.mktmpdir("eras-foundation-test")
  end

  def teardown
    FileUtils.remove_entry(@tmpdir) if @tmpdir && File.exist?(@tmpdir)
  end

  def write(relative_path, content, mode: "wb")
    path = File.join(@tmpdir, relative_path)
    FileUtils.mkdir_p(File.dirname(path))
    File.open(path, mode) { |file| file.write(content) }
    path
  end

  def validate!(config: { "languages" => ["en"], "timezone" => "America/Denver" }, build_time: Date.new(2026, 7, 15), **options)
    ErasSite::Foundation.validate!(
      source: @tmpdir,
      config: config,
      build_time: build_time,
      **options
    )
  end

  def assert_validation_error(pattern = nil, &block)
    error = assert_raises(ErasSite::ValidationError, &block)
    assert_match(pattern, error.message) if pattern
    error
  end
end

class Minitest::Test
  include ValidationTestSupport
end
