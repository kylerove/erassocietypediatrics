# frozen_string_literal: true

require "date"

module ErasSite
  class ContributorReverseIndex
    ROLE_ORDER = %w[
      leader past_leader champion reviewer author speaker chair moderator
      panelist facilitator meeting_contributor
    ].freeze
    SESSION_ROLE_MAP = {
      "speaker" => "speaker",
      "chair" => "chair",
      "moderator" => "moderator",
      "panelist" => "panelist",
      "facilitator" => "facilitator",
      "other" => "meeting_contributor"
    }.freeze
    REVIEWER_SOURCE_TYPES = {
      "protocols" => "protocol",
      "guidelines" => "guideline",
      "meetings" => "meeting",
      "meeting_sessions" => "meeting_agenda",
      "publications" => "publication",
      "resources" => "resource"
    }.freeze

    attr_reader :published, :build_date

    def initialize(published_indexes, build_date:)
      @published = published_indexes
      @build_date = build_date.is_a?(Date) ? build_date : build_date.to_date
    end

    def build
      index = published.fetch("contributors", {}).keys.each_with_object({}) do |contributor_id, memo|
        memo[contributor_id.to_s] = { "role_keys" => [], "role_sources" => {} }
      end

      scan_leadership(index)
      scan_protocols(index)
      scan_meetings(index)
      scan_guidelines_and_resources(index)
      scan_reviewers(index)
      finalize(index)
    end

    private

    def scan_leadership(index)
      active_contributors = {}
      records("leader_history").each do |source_id, record|
        contributor_id = record["leader_id"].to_s
        state = leadership_state(record)
        next if state == :future
        active_contributors[contributor_id] = true if state == :active
        add_edge(
          index,
          contributor_id,
          state == :active ? "leader" : "past_leader",
          source_type: "leader_history",
          source_id: source_id,
          source_field: "leader_id"
        )
      end
      active_contributors.each_key do |contributor_id|
        # Sources remain under past_leader; only the redundant public badge is
        # suppressed during finalization.
        index[contributor_id]["_has_active_leadership"] = true if index.key?(contributor_id)
      end
    end

    def leadership_state(record)
      starts = Date.iso8601(record.fetch("term_start"))
      ending = record["term_end"] && Date.iso8601(record["term_end"])
      return :future if starts > build_date
      return :past if ending && ending < build_date

      :active
    end

    def scan_protocols(index)
      records("protocols").each do |source_id, record|
        %w[surgery_champion_id anesthesiology_champion_id].each do |field|
          Array(record[field]).each do |contributor_id|
            add_edge(
              index,
              contributor_id,
              "champion",
              source_type: "protocol",
              source_id: source_id,
              source_field: field
            )
          end
        end
      end
    end

    def scan_meetings(index)
      records("meetings").each do |source_id, record|
        Array(record["contributor_id"]).each do |contributor_id|
          add_edge(
            index,
            contributor_id,
            "meeting_contributor",
            source_type: "meeting",
            source_id: source_id,
            source_field: "contributor_id"
          )
        end
      end

      records("meeting_sessions").each do |meeting_id, agenda|
        # Published indexes contain only dependency-complete agendas, including
        # a publishable parent meeting and every referenced contributor/resource.
        Array(agenda["sessions"]).each do |session|
          Array(session["contributors"]).each do |relationship|
            declared_role = relationship["role"]
            role_key = SESSION_ROLE_MAP.fetch(declared_role)
            add_edge(
              index,
              relationship["contributor_id"],
              role_key,
              source_type: "meeting_session",
              source_id: session["session_id"],
              source_field: "contributors",
              meeting_id: meeting_id.to_s,
              session_id: session["session_id"],
              declared_role: declared_role
            )
          end
        end
      end
    end

    def scan_guidelines_and_resources(index)
      { "guidelines" => "guideline", "resources" => "resource" }.each do |entity_type, source_type|
        records(entity_type).each do |source_id, record|
          Array(record["author_id"]).each do |contributor_id|
            add_edge(
              index,
              contributor_id,
              "author",
              source_type: source_type,
              source_id: source_id,
              source_field: "author_id"
            )
          end
        end
      end
    end

    def scan_reviewers(index)
      REVIEWER_SOURCE_TYPES.each do |entity_type, source_type|
        records(entity_type).each do |source_id, record|
          contributor_id = record["reviewer_id"]
          next if contributor_id.nil?
          add_edge(
            index,
            contributor_id,
            "reviewer",
            source_type: source_type,
            source_id: source_id,
            source_field: "reviewer_id"
          )
        end
      end
    end

    def add_edge(index, contributor_id, role_key, attributes)
      key = contributor_id.to_s
      return unless index.key?(key)

      edge = {
        "contributor_id" => key,
        "role_key" => role_key,
        "source_type" => attributes.fetch(:source_type),
        "source_id" => attributes.fetch(:source_id).to_s,
        "source_field" => attributes.fetch(:source_field)
      }
      %i[meeting_id session_id declared_role].each do |optional|
        edge[optional.to_s] = attributes[optional] if attributes.key?(optional)
      end
      sources = index[key]["role_sources"]
      sources[role_key] ||= []
      sources[role_key] << edge
    end

    def finalize(index)
      index.keys.sort_by { |key| [key.to_i, key] }.each_with_object({}) do |contributor_id, output|
        entry = index.fetch(contributor_id)
        source_roles = entry.fetch("role_sources").keys
        source_roles -= ["past_leader"] if entry.delete("_has_active_leadership")
        entry["role_keys"] = ROLE_ORDER.select { |role_key| source_roles.include?(role_key) }

        ordered_sources = ROLE_ORDER.each_with_object({}) do |role_key, memo|
          edges = entry["role_sources"][role_key]
          memo[role_key] = deep_freeze(edges) if edges && !edges.empty?
        end
        output[contributor_id] = deep_freeze(
          "role_keys" => entry["role_keys"].freeze,
          "role_sources" => ordered_sources.freeze
        )
      end.freeze
    end

    def records(entity_type)
      published.fetch(entity_type, {})
    end

    def deep_freeze(value)
      case value
      when Hash
        value.each { |key, item| deep_freeze(key); deep_freeze(item) }
      when Array
        value.each { |item| deep_freeze(item) }
      end
      value.freeze
    end
  end
end
