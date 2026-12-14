# frozen_string_literal: true

require_relative "test_helper"
require_relative "validation/fixture_repository"
require "json"
require "open3"

class AttachmentTest < Minitest::Test
  include FixtureRepository

  def test_public_build_keeps_only_publishable_managed_attachments
    build_complete_repository
    original = File.read(File.join(@tmpdir, "_data/resources/resource-1.yml"))
    draft = original.sub("resource_id: 1", "resource_id: 2")
                    .sub("example.pdf", "draft.pdf")
                    .sub('approved: "APPROVED"', 'approved: "NOT APPROVED"')
                    .sub("reviewer_id: 1", "reviewer_id: null")
                    .sub('review_date: "2026-07-15"', "review_date: null")
    write("_data/resources/resource-2.yml", draft)
    write("assets/resources/draft.pdf", "%PDF-draft")
    blocked = original.sub("resource_id: 1", "resource_id: 3")
                      .sub("example.pdf", "blocked.pdf")
                      .sub("author_id:\n  - 2", "author_id:\n  - 3")
    write("_data/resources/resource-3.yml", blocked)
    write("assets/resources/blocked.pdf", "%PDF-blocked")
    # A draft alias must not remove a file independently approved elsewhere.
    write("_data/resources/resource-4.yml", draft.sub("resource_id: 2", "resource_id: 4").sub("draft.pdf", "example.pdf"))
    write("assets/images/contributors/draft.png", png_bytes(320, 240))
    write("assets/images/institutions/unwired.svg", "<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>\n")
    # Load the Jekyll hook in its own process so unrelated fixture sites keep
    # their own plugin configuration.
    script = <<~RUBY
      require "jekyll"
      require "json"
      require #{File.expand_path("../_plugins/eras_foundation", __dir__).inspect}
      result = ErasSite::Foundation.validate!(source: ARGV.fetch(0), config: { "languages" => ["en"], "timezone" => "America/Denver" })
      file = Struct.new(:relative_path)
      paths = %w[
        /assets/resources/example.pdf
        /assets/resources/draft.pdf
        /assets/resources/blocked.pdf
        /assets/images/contributors/reviewer.png
        /assets/images/contributors/draft.png
        /assets/images/institutions/example.svg
        /assets/images/institutions/unwired.svg
        /assets/unmanaged.svg
      ]
      site = Struct.new(:data, :collections, :pages, :static_files).new({}, {}, [], paths.map { |path| file.new(path) })
      ErasSite::JekyllFoundationPlugin.publish(result, site)
      puts JSON.generate(site.static_files.map(&:relative_path))
    RUBY
    output, error, status = Open3.capture3(RbConfig.ruby, "-e", script, @tmpdir)
    assert status.success?, error
    assert_equal(
      %w[
        /assets/resources/example.pdf
        /assets/images/contributors/reviewer.png
        /assets/images/institutions/example.svg
        /assets/unmanaged.svg
      ],
      JSON.parse(output)
    )
  end
end
