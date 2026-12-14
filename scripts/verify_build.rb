# frozen_string_literal: true

require "pathname"
require "uri"
require "yaml"
require_relative "../lib/eras_site/image_inspector"

destination = Pathname(ARGV.fetch(0, "_site")).expand_path
abort("Build destination does not exist: #{destination}") unless destination.directory?

config_path = File.expand_path("../_config.yml", __dir__)
site_config = File.file?(config_path) ? (YAML.safe_load(File.read(config_path)) || {}) : {}
raw_site_url = ARGV[1] || ENV["SITE_URL"] || site_config["url"].to_s
site_origin = raw_site_url.strip.empty? ? nil : URI.parse(raw_site_url.strip)
site_baseurl = site_config["baseurl"].to_s.chomp("/")

failures = []
html_files = destination.glob("**/*.html").sort
failures << "no HTML pages were generated" if html_files.empty?
social_card_targets = []

prohibited_public_patterns = {
  "legacy PUB identity" => /Pediatric Urology Book/i,
  "internal approval state" => /NOT APPROVED/,
  "internal reviewer field" => /reviewer_id/,
  "prototype banner" => /Design prototype/i,
  "prototype illustrative notice" => /illustrative placeholders/i
}.freeze

prohibited_public_text_patterns = {
  "internal approval state" => /\bNOT APPROVED\b/,
  "internal approval key" => /(?:[\"']approved[\"']|\bapproved)\s*[:=]/i,
  "internal reviewer identifier" => /\breviewer_id\b/i,
  "internal review date" => /\breview_date\b/i,
  "local absolute filesystem path" => %r{(?:/Users/|/Library/WebServer/)},
  "prototype banner" => /Design prototype/i,
  "prototype illustrative notice" => /illustrative placeholders/i
}.freeze

def local_target(destination, source_file, raw_url, site_origin: nil, site_baseurl: "")
  return nil if raw_url.nil? || raw_url.empty?
  return nil if raw_url.start_with?("#", "mailto:", "tel:", "data:", "javascript:")

  uri = URI.parse(raw_url)
  if uri.scheme || uri.host
    return nil unless site_origin &&
                      uri.scheme == site_origin.scheme &&
                      uri.host == site_origin.host &&
                      uri.port == site_origin.port
  end

  path = uri.path
  return nil if path.nil? || path.empty?
  if !site_baseurl.empty? && (path == site_baseurl || path.start_with?("#{site_baseurl}/"))
    path = path.delete_prefix(site_baseurl)
    path = "/" if path.empty?
  end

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

  social_image = body.match(/<meta\s+property="og:image"\s+content="([^"]+)"/) && Regexp.last_match(1)
  if social_image.nil?
    failures << "#{relative}: missing social preview image"
  else
    social_target = local_target(destination, file, social_image, site_origin: site_origin, site_baseurl: site_baseurl)
    if social_target == :invalid || social_target.nil?
      failures << "#{relative}: social preview image must be a local generated asset"
    elsif !social_target.to_s.start_with?(destination.join("assets/generated/social").to_s)
      failures << "#{relative}: social preview image is not route-generated"
    else
      social_card_targets << social_target
    end
  end

  body.scan(/\b(?:href|src)="([^"]+)"/).flatten.each do |url|
    target = local_target(destination, file, url, site_origin: site_origin, site_baseurl: site_baseurl)
    if target == :invalid
      failures << "#{relative}: invalid URL #{url.inspect}"
    elsif target && !target.exist?
      failures << "#{relative}: broken internal target #{url.inspect}"
    end
  end
end

social_card_targets.uniq.each do |target|
  relative = target.relative_path_from(destination)
  unless target.file?
    failures << "missing generated social preview #{relative}"
    next
  end
  info = ErasSite::ImageInspector.inspect(target)
  unless info.format == :png && info.width == 1200 && info.height == 630
    failures << "#{relative}: generated social preview must be a 1200x630 PNG"
  end
end
if social_card_targets.length != html_files.length
  failures << "expected one generated social preview for each HTML page"
end
leftover_social_svgs = destination.glob("assets/generated/social/**/*.svg")
failures << "intermediate SVG social cards were not cleaned up (#{leftover_social_svgs.length})" unless leftover_social_svgs.empty?

public_text_extensions = %w[.css .html .js .json .svg .txt .webmanifest .xml].freeze
destination.glob("**/*").sort.each do |file|
  next unless file.file? && public_text_extensions.include?(file.extname.downcase)

  body = file.binread.force_encoding(Encoding::UTF_8)
  relative = file.relative_path_from(destination)
  unless body.valid_encoding?
    failures << "#{relative}: invalid UTF-8 public text asset"
    next
  end
  prohibited_public_text_patterns.each do |label, pattern|
    failures << "#{relative}: contains #{label}" if body.match?(pattern)
  end
end

%w[
  assets/generated/search-index-en.json
  assets/generated/contributor-institutions-map.svg
  favicon.svg
  manifest.webmanifest
  sitemap.xml
].each do |relative|
  failures << "missing generated/public asset #{relative}" unless destination.join(relative).file?
end

sitemap_path = destination.join("sitemap.xml")
if sitemap_path.file?
  sitemap = sitemap_path.binread.force_encoding(Encoding::UTF_8)
  %w[/403.html /404.html /500.html].each do |error_route|
    failures << "sitemap exposes error route #{error_route}" if sitemap.include?(error_route)
  end
end

private_roots = %w[.github _data _r _references deploy docs lib outputs scripts test tmp].freeze
private_roots.each do |root|
  failures << "private source tree was published: #{root}/" if destination.join(root).exist?
end


%w[
  Gemfile
  Gemfile.lock
  LICENSE
  Rakefile
  README.md
  THIRD_PARTY_NOTICES.md
  renv.lock
].each do |relative|
  failures << "private repository file was published: #{relative}" if destination.join(relative).exist?
end

unless failures.empty?
  warn failures.uniq.sort.map { |failure| "ERROR: #{failure}" }.join("\n")
  exit 1
end

puts "Verified #{html_files.length} generated HTML pages and their local asset links."
