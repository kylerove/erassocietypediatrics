# frozen_string_literal: true

require "psych"
require_relative "errors"

module ErasSite
  # Parses author-controlled YAML only after inspecting Psych's syntax tree.
  # This catches duplicate keys before Hash construction can silently discard
  # them and rejects YAML features that are deliberately outside the authoring
  # contract.
  module RawYaml
    module_function

    def load_file(path, expected_root: :mapping, collector: nil)
      bytes = File.binread(path)
      parse(bytes, label: path.to_s, expected_root: expected_root, collector: collector)
    rescue Errno::ENOENT
      report(collector, path.to_s, "file does not exist")
    rescue Errno::EACCES => error
      report(collector, path.to_s, "cannot be read: #{error.message}")
    end

    def parse(source, label:, expected_root: :mapping, collector: nil)
      text = validate_encoding_and_lines(source, label, collector)
      return nil unless text

      if text.lines.any? { |line| line.start_with?("%") }
        return report(collector, label, "YAML directives are prohibited")
      end

      stream = Psych.parse_stream(text, filename: label)
      unless stream.children.length == 1
        return report(collector, label, "must contain exactly one YAML document")
      end

      document = stream.children.first
      root = document&.root
      unless root
        return report(collector, label, "YAML document is empty")
      end

      ast_issues = []
      inspect_node(root, label, ast_issues)
      unless ast_issues.empty?
        if collector
          ast_issues.each { |message| collector.add(label, message) }
          return nil
        end
        raise ValidationError, ast_issues.map { |message| Issue.new(path: label, message: message) }
      end

      expected_class = expected_root == :sequence ? Psych::Nodes::Sequence : Psych::Nodes::Mapping
      unless root.is_a?(expected_class)
        return report(collector, label, "root must be a YAML #{expected_root}")
      end

      value = Psych.safe_load(
        text,
        permitted_classes: [],
        permitted_symbols: [],
        aliases: false,
        filename: label,
        symbolize_names: false,
        freeze: false
      )
      expected_ruby_class = expected_root == :sequence ? Array : Hash
      unless value.is_a?(expected_ruby_class)
        return report(collector, label, "root must load as a #{expected_ruby_class}")
      end
      value
    rescue Psych::SyntaxError => error
      report(collector, label, "malformed YAML at line #{error.line}: #{error.problem}")
    rescue Psych::Exception => error
      report(collector, label, "unsafe YAML: #{error.message}")
    end

    def validate_encoding_and_lines(source, label, collector)
      text = source.dup.force_encoding(Encoding::UTF_8)
      return report(collector, label, "must be valid UTF-8") unless text.valid_encoding?
      return report(collector, label, "must use LF line endings; CR bytes are prohibited") if text.include?("\r")
      return report(collector, label, "file is empty") if text.empty?

      text
    end

    def inspect_node(node, label, issues)
      if node.is_a?(Psych::Nodes::Alias)
        issues << "YAML aliases are prohibited"
        return
      end

      if node.respond_to?(:anchor) && node.anchor
        issues << "YAML anchors are prohibited"
      end
      if node.respond_to?(:tag) && node.tag
        issues << "explicit and custom YAML tags are prohibited"
      end

      case node
      when Psych::Nodes::Mapping
        inspect_mapping(node, label, issues)
      when Psych::Nodes::Sequence
        if node.style == Psych::Nodes::Sequence::FLOW && !node.children.empty?
          issues << "flow-style YAML sequences are prohibited; use block-style lists"
        end
        node.children.each { |child| inspect_node(child, label, issues) }
      else
        Array(node.respond_to?(:children) ? node.children : nil).each do |child|
          inspect_node(child, label, issues)
        end
      end
    end

    def inspect_mapping(node, _label, issues)
      seen = {}
      node.children.each_slice(2) do |key_node, value_node|
        unless key_node.is_a?(Psych::Nodes::Scalar)
          issues << "mapping keys must be scalar strings"
          inspect_node(key_node, nil, issues)
          inspect_node(value_node, nil, issues)
          next
        end

        key = key_node.value.to_s
        issues << "duplicate mapping key `#{key}`" if seen.key?(key)
        seen[key] = true
        issues << "YAML merge keys are prohibited" if key == "<<"
        inspect_node(key_node, nil, issues)
        inspect_node(value_node, nil, issues)
      end
    end

    def report(collector, label, message)
      if collector
        collector.add(label, message)
        nil
      else
        raise ValidationError, [Issue.new(path: label, message: message)]
      end
    end
  end
end
