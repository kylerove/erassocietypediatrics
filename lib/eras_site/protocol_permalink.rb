# frozen_string_literal: true

module ErasSite
  module ProtocolPermalink
    module_function

    def build(institution_names:, specialty:, protocol_name:)
      institutions = Array(institution_names)
      return if institutions.empty?

      institution_components = institutions.length >= 3 ? ["Multicenter"] : institutions
      components = [*institution_components, specialty, protocol_name]
      return if components.any? { |component| !present?(component) }

      slugs = components.map { |component| slugify(component) }
      return if slugs.any?(&:empty?)

      "/protocols/#{slugs.join("-")}/"
    end

    def slugify(value)
      value.to_s
           .unicode_normalize(:nfkd)
           .encode("ASCII", invalid: :replace, undef: :replace, replace: "")
           .downcase
           .gsub(/[^a-z0-9]+/, "-")
           .gsub(/\A-+|-+\z/, "")
    end

    def present?(value)
      value.is_a?(String) && !value.strip.empty?
    end
    private_class_method :present?
  end
end
