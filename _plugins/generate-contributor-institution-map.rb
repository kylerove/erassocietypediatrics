# frozen_string_literal: true

require "open3"
require "tmpdir"

module Jekyll
  class ContributorInstitutionMapGenerator < Generator
    safe false
    priority :highest

    SCRIPT_RELATIVE_PATH = "_r/generate-contributor-institution-map.R"
    CONTRIBUTORS_RELATIVE_PATH = "_data/contributors"
    INSTITUTIONS_RELATIVE_PATH = "_data/institutions"
    OUTPUT_RELATIVE_PATH = "assets/generated/contributor-institutions-map.svg"

    def generate(site)
      return unless default_language_build?(site)

      contributors_path = site.in_source_dir(CONTRIBUTORS_RELATIVE_PATH)
      institutions_path = site.in_source_dir(INSTITUTIONS_RELATIVE_PATH)
      missing_paths = [contributors_path, institutions_path].reject { |path| File.directory?(path) }

      if missing_paths.length == 2
        Jekyll.logger.warn(
          "Contributor map:",
          "skipping generation until _data/contributors/ and _data/institutions/ are added."
        )
        return
      end

      unless missing_paths.empty?
        missing_relative_paths = missing_paths.map { |path| path.delete_prefix("#{site.source}/") }
        raise Jekyll::Errors::FatalException,
              "Contributor map cannot be generated; missing #{missing_relative_paths.join(', ')}"
      end

      script_path = site.in_source_dir(SCRIPT_RELATIVE_PATH)
      unless File.file?(script_path)
        raise Jekyll::Errors::FatalException,
              "Contributor map generator is missing: #{SCRIPT_RELATIVE_PATH}"
      end

      svg = nil
      stdout = nil
      stderr = nil
      Dir.mktmpdir("eras-contributor-map-") do |temporary_directory|
        output_path = File.join(temporary_directory, File.basename(OUTPUT_RELATIVE_PATH))
        command = [
          ENV.fetch("RSCRIPT", "Rscript"),
          script_path,
          "--contributors", contributors_path,
          "--institutions", institutions_path,
          "--output", output_path
        ]

        working_directory = [site.source, File.expand_path("..", __dir__)].find do |dir|
          File.file?(File.join(dir, ".Rprofile"))
        end || site.source
        stdout, stderr, status = Open3.capture3(*command, chdir: working_directory)
        unless status.success?
          details = stderr.strip.empty? ? stdout.strip : stderr.strip
          raise Jekyll::Errors::FatalException,
                "Contributor map generation failed (exit #{status.exitstatus}): #{details}"
        end

        unless File.file?(output_path) && File.size?(output_path)
          raise Jekyll::Errors::FatalException,
                "Contributor map generator did not create #{OUTPUT_RELATIVE_PATH}"
        end

        svg = File.binread(output_path).force_encoding(Encoding::UTF_8)
        unless svg.valid_encoding?
          raise Jekyll::Errors::FatalException,
                "Contributor map generator produced invalid UTF-8"
        end
      end

      add_generated_page(site, svg)
      Jekyll.logger.warn("Contributor map:", stderr.strip) unless stderr.strip.empty?
      Jekyll.logger.info("Contributor map:", stdout.strip)
    rescue Errno::ENOENT => error
      raise Jekyll::Errors::FatalException,
            "Contributor map generator could not start: #{error.message}"
    end

    private

    def default_language_build?(site)
      return true unless site.respond_to?(:active_lang) && site.respond_to?(:default_lang)

      site.active_lang == site.default_lang
    end

    def add_generated_page(site, svg)
      output_url = "/#{OUTPUT_RELATIVE_PATH}"
      source_conflict = site.static_files.any? do |file|
        file.relative_path.delete_prefix("/") == OUTPUT_RELATIVE_PATH
      end
      page_conflict = site.pages.any? { |page| page.url == output_url }
      if source_conflict || page_conflict
        raise Jekyll::Errors::FatalException,
              "Contributor map output conflicts with an existing source: #{OUTPUT_RELATIVE_PATH}"
      end

      page = Jekyll::PageWithoutAFile.new(
        site,
        site.source,
        File.dirname(OUTPUT_RELATIVE_PATH),
        File.basename(OUTPUT_RELATIVE_PATH)
      )
      page.content = svg
      page.data["layout"] = nil
      page.data["render_with_liquid"] = false
      page.data["sitemap"] = false
      site.pages << page
    end
  end
end
