# frozen_string_literal: true

module ErasSite
  class FoundationResult
    attr_reader :approved_indexes, :contributor_relationships, :pages, :ui_translations,
                :bibliography_citekeys, :build_date

    def initialize(approved_indexes:, contributor_relationships:, pages:, ui_translations:, bibliography_citekeys:, build_date:)
      @approved_indexes = approved_indexes
      @contributor_relationships = contributor_relationships
      @pages = pages.freeze
      @ui_translations = ui_translations
      @bibliography_citekeys = bibliography_citekeys.freeze
      @build_date = build_date
      freeze
    end

    def liquid_payload
      {
        "entities" => approved_indexes,
        "contributor_relationships" => contributor_relationships
      }.freeze
    end

    def entity_page_publishable?(data)
      if data.key?("protocol_id")
        approved_indexes.fetch("protocols", {}).key?(data["protocol_id"].to_s)
      elsif data.key?("meeting_id")
        approved_indexes.fetch("meetings", {}).key?(data["meeting_id"].to_s)
      else
        true
      end
    end
  end
end
