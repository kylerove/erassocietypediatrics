# frozen_string_literal: true

require_relative "raw_yaml"

module ErasSite
  class UiTranslationsValidator
    attr_reader :source, :locales, :collector

    def initialize(source:, locales:, collector:)
      @source = File.expand_path(source)
      @locales = locales.map(&:to_s)
      @collector = collector
    end

    def validate
      path = File.join(source, "_data", "translations.yml")
      unless File.file?(path) && !File.symlink?(path)
        collector.add(relative(path), "required UI translation dictionary is missing")
        return {}.freeze
      end
      records = RawYaml.load_file(path, expected_root: :sequence, collector: collector)
      return {}.freeze unless records.is_a?(Array)

      by_locale = {}
      records.each_with_index do |record, index|
        label = "_data/translations.yml[#{index}]"
        unless record.is_a?(Hash)
          collector.add(label, "translation record must be a mapping")
          next
        end
        keys = record.keys
        collector.add(label, "translation keys must be strings") unless keys.all? { |key| key.is_a?(String) }
        collector.add(label, "language must be the first key") unless keys.first == "language"
        locale = record["language"]
        unless locale.is_a?(String) && locales.include?(locale)
          collector.add(label, "language must exactly match one configured locale")
          next
        end
        if by_locale.key?(locale)
          collector.add(label, "duplicate translation record for locale `#{locale}`")
          next
        end
        interface_keys = keys.grep(String) - ["language"]
        collector.add(label, "translation record must contain interface strings") if interface_keys.empty?
        interface_keys.each do |key|
          collector.add(label, "interface key `#{key}` must be snake_case") unless key.match?(/\A[a-z][a-z0-9]*(?:_[a-z0-9]+)*\z/)
          value = record[key]
          unless value.is_a?(String) && !value.strip.empty?
            collector.add(label, "interface value `#{key}` must be a nonblank string")
          end
          if value.is_a?(String) && (value.match?(/\{[{%]/) || value.match?(/<\/?[A-Za-z][^>]*>/))
            collector.add(label, "interface value `#{key}` may not contain Liquid or raw HTML")
          end
        end
        by_locale[locale] = record
      end

      missing = locales - by_locale.keys
      missing.each { |locale| collector.add("_data/translations.yml", "missing configured locale record `#{locale}`") }
      collector.add("_data/translations.yml", "English (`en`) translation record is required") unless by_locale.key?("en")

      english_keys = by_locale.fetch("en", {}).keys - ["language"]
      by_locale.each do |locale, record|
        keys = record.keys - ["language"]
        missing_keys = english_keys - keys
        extra_keys = keys - english_keys
        collector.add("_data/translations.yml", "locale `#{locale}` is missing key(s): #{missing_keys.join(', ')}") unless missing_keys.empty?
        collector.add("_data/translations.yml", "locale `#{locale}` has extra key(s): #{extra_keys.join(', ')}") unless extra_keys.empty?
      end

      by_locale.keys.sort.each_with_object({}) { |locale, memo| memo[locale] = by_locale[locale].freeze }.freeze
    end

    private

    def relative(path)
      path.delete_prefix(source + File::SEPARATOR)
    end
  end
end
