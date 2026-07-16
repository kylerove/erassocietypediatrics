# frozen_string_literal: true

require "pathname"
require "uri"

destination = Pathname(ARGV.fetch(0, "_site")).expand_path
abort("Build destination does not exist: #{destination}") unless destination.directory?

failures = []
html_files = destination.glob("**/*.html").sort
failures << "no HTML pages were generated" if html_files.empty?

prohibited_public_patterns = {
  "legacy PUB identity" => /Pediatric Urology Book/i,
  "internal approval state" => /NOT APPROVED/,
  "internal reviewer field" => /reviewer_id/,
  "prototype banner" => /Design prototype/i,
  "prototype illustrative notice" => /illustrative placeholders/i
}.freeze

def local_target(destination, source_file, raw_url)
  return nil if raw_url.nil? || raw_url.empty?
  return nil if raw_url.start_with?("#", "mailto:", "tel:", "data:", "javascript:")

  uri = URI.parse(raw_url)
  return nil if uri.scheme || uri.host

  path = uri.path
  return nil if path.nil? || path.empty?

  candidate = if path.start_with?("/")
                destination.join(path.delete_prefix("/"))
              else
                source_file.dirname.join(path)
              end
  candidate = candidate.join("index.html") if path.end_with?("/")
  candidate = candidate.sub_ext(".html") if candidate.extname.empty? && !candidate.exist?
  candidate.cleanpath
rescue URI::InvalidURIError
  :invalid
end

html_files.each do |file|
  body = file.binread.force_encoding(Encoding::UTF_8)
  relative = file.relative_path_from(destination)
  failures << "#{relative}: invalid UTF-8" unless body.valid_encoding?
  failures << "#{relative}: missing HTML language" unless body.match?(/<html\s+lang="[a-z]{2}(?:-[A-Z]{2})?"/)
  failures << "#{relative}: missing title" unless body.match?(%r{<title>.+?</title>}m)
  failures << "#{relative}: missing meta description" unless body.match?(/<meta\s+name="description"\s+content="[^"]+"/)
  failures << "#{relative}: missing skip link" unless body.include?("href=\"#main-content\"")
  failures << "#{relative}: missing main landmark" unless body.include?("<main id=\"main-content\"")
  failures << "#{relative}: missing site footer" unless body.include?("class=\"site-footer\"")
  unless relative.to_s == "index.html"
    failures << "#{relative}: missing breadcrumb landmark" unless body.include?("class=\"breadcrumb-nav\"")
  end

  prohibited_public_patterns.each do |label, pattern|
    failures << "#{relative}: contains #{label}" if body.match?(pattern)
  end

  body.scan(/\b(?:href|src)="([^"]+)"/).flatten.each do |url|
    target = local_target(destination, file, url)
    if target == :invalid
      failures << "#{relative}: invalid URL #{url.inspect}"
    elsif target && !target.exist?
      failures << "#{relative}: broken internal target #{url.inspect}"
    end
  end
end

%w[
  assets/generated/search-index-en.json
  assets/generated/contributor-institutions-map.svg
  favicon.svg
  manifest.webmanifest
].each do |relative|
  failures << "missing generated/public asset #{relative}" unless destination.join(relative).file?
end

private_roots = %w[docs outputs tmp test _r].freeze
private_roots.each do |root|
  failures << "private source tree was published: #{root}/" if destination.join(root).exist?
end

unless failures.empty?
  warn failures.uniq.sort.map { |failure| "ERROR: #{failure}" }.join("\n")
  exit 1
end

puts "Verified #{html_files.length} generated HTML pages and their local asset links."
