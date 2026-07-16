# frozen_string_literal: true

require_relative "repository_validator"

module ErasSite
  module Foundation
    module_function

    def validate!(source:, config: {}, build_time: nil, validate_pages: true, validate_ui_translations: true)
      RepositoryValidator.new(
        source: source,
        config: config,
        build_time: build_time,
        validate_pages: validate_pages,
        validate_ui_translations: validate_ui_translations
      ).validate!
    end
  end
end
