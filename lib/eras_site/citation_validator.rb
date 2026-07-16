# frozen_string_literal: true

require_relative "bibliography_validator"

module ErasSite
  class CitationValidator
    CITATION_START = /\{%-?\s*(cite|reference)(?=\s|-%\}|%\})/.freeze
    IGNORED_LIQUID_BLOCK = /\{%-?\s*(raw|comment)\s*-?%\}.*?\{%-?\s*end\1\s*-?%\}/m.freeze
    EMPTY_KEYS = [].freeze

    attr_reader :bibliography, :collector

    def initialize(bibliography:, collector:)
      @bibliography = bibliography
      @collector = collector
    end

    def validate(pages)
      pages.each { |page| validate_page(page) }
      pages
    end

    private

    def validate_page(page)
      body, first_body_line = markdown_body(page.path)
      unless body
        page.citation_keys = EMPTY_KEYS
        return
      end

      body = mask_ignored_blocks(body)
      ordered = []
      seen = {}
      offset = 0

      while (match = body.match(CITATION_START, offset))
        closing = body.index("%}", match.begin(0))
        unless closing
          add(page, line_for(body, match.begin(0), first_body_line), "malformed #{match[1]} tag is missing its closing `%}`")
          break
        end

        tag = body[match.begin(0)...(closing + 2)]
        validate_tag(page, tag, match[1], body, match.begin(0), first_body_line).each do |citekey|
          next if seen.key?(citekey)

          seen[citekey] = true
          ordered << citekey.dup.freeze
        end
        offset = closing + 2
      end

      page.citation_keys = ordered.freeze
    end

    def validate_tag(page, tag, tag_name, body, offset, first_body_line)
      line = line_for(body, offset, first_body_line)
      if tag.include?("\n")
        add(page, line, "#{tag_name} tag must remain on one line")
        return EMPTY_KEYS
      end

      inner = tag.sub(/\A\{%-?/, "").sub(/-?%\}\z/, "").strip
      name, *arguments = inner.split(/\s+/)
      unless name == tag_name
        add(page, line, "malformed #{tag_name} tag")
        return EMPTY_KEYS
      end
      if arguments.any? { |argument| argument == "--file" || argument.start_with?("--file=") }
        add(page, line, "#{tag_name} tag may not use the prohibited `--file` argument")
        return EMPTY_KEYS
      end
      if arguments.empty?
        add(page, line, "#{tag_name} tag requires at least one BibTeX citekey")
        return EMPTY_KEYS
      end
      if tag_name == "reference" && arguments.length != 1
        add(page, line, "reference tag requires exactly one BibTeX citekey")
        return EMPTY_KEYS
      end

      valid = []
      arguments.each do |citekey|
        unless citekey.match?(BibliographyValidator::CITEKEY_PATTERN)
          add(page, line, "#{tag_name} tag contains malformed BibTeX citekey `#{citekey}`")
          next
        end
        unless bibliography.key?(citekey)
          add(page, line, "#{tag_name} tag citekey `#{citekey}` does not resolve exactly once in references.bib")
          next
        end
        valid << citekey
      end
      valid
    end

    def markdown_body(path)
      text = File.binread(path).force_encoding(Encoding::UTF_8)
      lines = text.lines
      closing_index = (1...lines.length).find do |index|
        lines[index] == "---\n" || (index == lines.length - 1 && lines[index] == "---")
      end
      return [nil, nil] unless closing_index

      [Array(lines[(closing_index + 1)..]).join, closing_index + 2]
    end

    def mask_ignored_blocks(body)
      body.gsub(IGNORED_LIQUID_BLOCK) { |block| block.gsub(/[^\n]/, " ") }
    end

    def line_for(body, offset, first_body_line)
      first_body_line + body[0...offset].count("\n")
    end

    def add(page, line, message)
      collector.add("#{page.relative_path}:#{line}", message)
    end
  end
end
