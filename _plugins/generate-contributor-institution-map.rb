# frozen_string_literal: true

require "open3"

module Jekyll
  class ContributorInstitutionMapGenerator < Generator
    safe false
    priority :highest

    SCRIPT_RELATIVE_PATH = "_r/generate-contributor-institution-map.R"
    CONTRIBUTORS_RELATIVE_PATH = "_data/contributors"
    INSTITUTIONS_RELATIVE_PATH = "_data/institutions"
    OUTPUT_RELATIVE_PATH = "assets/generated/contributor-institutions-map.svg"

    def generate(site)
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

      output_path = site.in_source_dir(OUTPUT_RELATIVE_PATH)
      command = [
        ENV.fetch("RSCRIPT", "Rscript"),
        script_path,
        "--contributors", contributors_path,
        "--institutions", institutions_path,
        "--output", output_path
      ]

      stdout, stderr, status = Open3.capture3(*command, chdir: site.source)
      unless status.success?
        details = stderr.strip.empty? ? stdout.strip : stderr.strip
        raise Jekyll::Errors::FatalException,
              "Contributor map generation failed (exit #{status.exitstatus}): #{details}"
      end

      unless File.file?(output_path) && File.size?(output_path)
        raise Jekyll::Errors::FatalException,
              "Contributor map generator did not create #{OUTPUT_RELATIVE_PATH}"
      end

      add_generated_static_file(site)
      Jekyll.logger.warn("Contributor map:", stderr.strip) unless stderr.strip.empty?
      Jekyll.logger.info("Contributor map:", stdout.strip)
    rescue Errno::ENOENT => error
      raise Jekyll::Errors::FatalException,
            "Contributor map generator could not start: #{error.message}"
    end

    private

    def add_generated_static_file(site)
      return if site.static_files.any? do |file|
        file.relative_path.delete_prefix("/") == OUTPUT_RELATIVE_PATH
      end

      site.static_files << Jekyll::StaticFile.new(
        site,
        site.source,
        File.dirname(OUTPUT_RELATIVE_PATH),
        File.basename(OUTPUT_RELATIVE_PATH)
      )
    end
  end
end
