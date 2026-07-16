# frozen_string_literal: true

module ErasSite
  Issue = Struct.new(:path, :message, keyword_init: true) do
    def to_s
      path.to_s.empty? ? message : "#{path}: #{message}"
    end
  end

  class ValidationError < StandardError
    attr_reader :issues

    def initialize(issues)
      @issues = Array(issues).freeze
      super(build_message)
    end

    private

    def build_message
      heading = "ERAS foundation validation failed with #{issues.length} issue"
      heading += "s" unless issues.length == 1
      ([heading] + issues.map { |issue| "- #{issue}" }).join("\n")
    end
  end

  class IssueCollector
    attr_reader :issues

    def initialize
      @issues = []
    end

    def add(path, message)
      issues << Issue.new(path: path, message: message)
      nil
    end

    def capture(path)
      yield
    rescue ValidationError => error
      error.issues.each { |issue| issues << issue }
      nil
    rescue StandardError => error
      add(path, "#{error.class}: #{error.message}")
    end

    def raise_if_any!
      raise ValidationError, issues unless issues.empty?
    end
  end
end
