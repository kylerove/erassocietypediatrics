# frozen_string_literal: true

require "bibtex"
require_relative "raw_yaml"

module ErasSite
  class BibliographyValidator
    CITEKEY_PATTERN = /\A[A-Za-z0-9][A-Za-z0-9_.:+\/-]*\z/.freeze
    ENTRY_HEADER_PATTERN = /^[ \t]*@([A-Za-z]+)[ \t\r\n]*[\{(][ \t\r\n]*([^,\s]+)[ \t\r\n]*,/m.freeze
    NON_ENTRY_TYPES = %w[comment preamble string].freeze

    attr_reader :source, :collector

    def initialize(source:, collector:)
      @source = File.expand_path(source)
      @collector = collector
    end

    def validate
      path = File.join(source, "_references", "references.bib")
      unless File.file?(path) && !File.symlink?(path)
        collector.add("_references/references.bib", "canonical bibliography is missing")
        return {}.freeze
      end

      bytes = File.binread(path)
      text = if bytes.empty?
               ""
             else
               RawYaml.validate_encoding_and_lines(bytes, "_references/references.bib", collector)
             end
      return {}.freeze unless text

      validate_raw_citekeys(text)
      bibliography = parse(text)
      return {}.freeze unless bibliography

      bibliography.errors.each do |error|
        collector.add("_references/references.bib", "malformed BibTeX: #{one_line(error)}")
      end

      bibliography.each_with_object({}) do |element, entries|
        next unless element.is_a?(BibTeX::Entry)

        citekey = element.key.to_s
        unless citekey.match?(CITEKEY_PATTERN)
          collector.add("_references/references.bib", "malformed BibTeX citekey `#{citekey}`")
          next
        end
        unless element.valid?
          collector.add(
            "_references/references.bib",
            "BibTeX entry `#{citekey}` is missing required metadata for @#{element.type}"
          )
        end
        entries[citekey] = element unless entries.key?(citekey)
      end.freeze
    end

    private

    def parse(text)
      BibTeX.parse(text, parse_names: false, parse_months: false)
    rescue BibTeX::ParseError, BibTeX::BibTeXError, ArgumentError => error
      collector.add("_references/references.bib", "malformed BibTeX: #{one_line(error.message)}")
      nil
    end

    # bibtex-ruby makes colliding keys unique while adding entries to a
    # Bibliography. Preserve the source contract by detecting duplicates before
    # construction changes them.
    def validate_raw_citekeys(text)
      seen = {}
      text.scan(ENTRY_HEADER_PATTERN) do |entry_type, citekey|
        next if NON_ENTRY_TYPES.include?(entry_type.downcase)

        unless citekey.match?(CITEKEY_PATTERN)
          collector.add("_references/references.bib", "malformed BibTeX citekey `#{citekey}`")
          next
        end
        if seen.key?(citekey)
          collector.add("_references/references.bib", "duplicate BibTeX citekey `#{citekey}`")
        else
          seen[citekey] = true
        end
      end
    end

    def one_line(value)
      value.to_s.gsub(/\s+/, " ").strip
    end
  end
end
