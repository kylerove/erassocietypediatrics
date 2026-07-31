# frozen_string_literal: true

module ErasSite
  class FoundationResult
    attr_reader :approved_indexes, :published_indexes, :withheld_approved_records,
                :contributor_relationships, :pages, :ui_translations,
                :bibliography_citekeys, :citation_keys_by_path, :build_date

    def initialize(approved_indexes:, published_indexes:, withheld_approved_records:,
                   contributor_relationships:, pages:, ui_translations:,
                   bibliography_citekeys:, build_date:)
      @approved_indexes = approved_indexes
      @published_indexes = published_indexes
      @withheld_approved_records = withheld_approved_records
      @contributor_relationships = contributor_relationships
      @pages = pages.freeze
      @ui_translations = ui_translations
      @bibliography_citekeys = bibliography_citekeys.freeze
      @citation_keys_by_path = pages.sort_by(&:relative_path).each_with_object({}) do |page, mapping|
        path = page.relative_path.to_s.dup.freeze
        mapping[path] = page.citation_keys || [].freeze
      end.freeze
      @build_date = build_date
      freeze
    end

    def liquid_payload
      {
        "entities" => published_indexes,
        "contributor_relationships" => contributor_relationships,
        "citation_keys_by_path" => citation_keys_by_path
      }.freeze
    end

    def entity_page_publishable?(data)
      if data.key?("protocol_id")
        published_indexes.fetch("protocols", {}).key?(data["protocol_id"].to_s)
      elsif data.key?("meeting_id")
        published_indexes.fetch("meetings", {}).key?(data["meeting_id"].to_s)
      else
        true
      end
    end
  end
end
