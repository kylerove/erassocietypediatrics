# frozen_string_literal: true

require "jekyll"

module ErasSite
  class PresentationGenerator < Jekyll::Generator
    safe true
    priority :highest

    PHASES = {
      "preop" => "preoperative",
      "intraop" => "intraoperative",
      "postop" => "postoperative",
      "home" => "home_phase"
    }.freeze
    SESSION_ROLE_KEYS = {
      "other" => "meeting_contributor"
    }.freeze

    def generate(site)
      indexes = site.data.fetch("entities", {})
      published = indexes.each_with_object({}) do |(type, records), output|
        output[type] = records.map { |id, record| present_record(record).merge("eras_id" => id) }
      end
      indexed = published.transform_values do |records|
        records.each_with_object({}) { |record, memo| memo[record.fetch("eras_id").to_s] = record }
      end

      enrich_institutions(indexed)
      enrich_contributors(site, indexed)
      enrich_resources(indexed)
      enrich_process_measures(indexed)
      enrich_protocols(site, indexed)
      enrich_meetings(site, indexed)
      enrich_guidelines(indexed)
      enrich_publications(indexed)
      enrich_leadership(indexed)

      site.data["eras"] = {
        "published" => published,
        "indexes" => indexed
      }
      decorate_entity_pages(site, indexed)
    end

    private

    def present_record(record)
      record.each_with_object({}) do |(key, value), output|
        next if %w[approved reviewer_id review_date].include?(key)
        output[key] = deep_copy(value)
      end
    end

    def deep_copy(value)
      case value
      when Hash
        value.each_with_object({}) { |(key, item), copy| copy[key] = deep_copy(item) }
      when Array
        value.map { |item| deep_copy(item) }
      when String
        value.dup
      else
        value
      end
    end

    def enrich_institutions(indexed)
      indexed.fetch("institutions", {}).each do |id, institution|
        institution["eras_url"] = "/institutions/#institution-#{id}"
      end
    end

    def enrich_contributors(site, indexed)
      institutions = indexed.fetch("institutions", {})
      relationships = site.data.dig("derived", "contributor_relationships") || {}
      indexed.fetch("contributors", {}).each do |id, contributor|
        linked = Array(contributor["institution_id"]).filter_map { |institution_id| institutions[institution_id.to_s] }
        contributor["eras_institutions"] = linked
        contributor["eras_institution_names"] = linked.map { |institution| institution["name"] }
        contributor["eras_role_keys"] = Array(relationships.dig(id, "role_keys"))
        contributor["eras_url"] = "/contributors/#contributor-#{id}"
      end
    end

    def enrich_resources(indexed)
      contributors = indexed.fetch("contributors", {})
      institutions = indexed.fetch("institutions", {})
      indexed.fetch("resources", {}).each_value do |resource|
        resource["eras_authors"] = Array(resource["author_id"]).filter_map { |id| contributors[id.to_s] }
        resource["eras_institutions"] = Array(resource["institution_id"]).filter_map { |id| institutions[id.to_s] }
      end
    end

    def enrich_process_measures(indexed)
      indexed.fetch("process_measures", {}).each_value do |measure|
        phase = measure["phase_of_care"]
        measure["eras_phase_translation_key"] = PHASES[phase]
      end
    end

    def enrich_protocols(site, indexed)
      institutions = indexed.fetch("institutions", {})
      contributors = indexed.fetch("contributors", {})
      resources = indexed.fetch("resources", {})
      relationships = indexed.fetch("protocol_process_measures", {})
      measures = indexed.fetch("process_measures", {})
      logics = indexed.fetch("protocol_process_measures_logic", {})

      indexed.fetch("protocols", {}).each do |id, protocol|
        linked_institutions = Array(protocol["institution_id"]).filter_map { |value| institutions[value.to_s] }
        protocol["eras_institutions"] = linked_institutions
        protocol["eras_institution_names"] = linked_institutions.map { |institution| institution["name"] }
        protocol["eras_surgery_champions"] = Array(protocol["surgery_champion_id"]).filter_map { |value| contributors[value.to_s] }
        protocol["eras_anesthesia_champions"] = Array(protocol["anesthesiology_champion_id"]).filter_map { |value| contributors[value.to_s] }
        protocol["eras_resources"] = Array(protocol["resource_id"]).filter_map { |value| resources[value.to_s] }
        protocol["eras_reference_keys"] = Array(protocol["publication_id"])
        protocol["eras_url"] = entity_url(site, "protocols", "protocol_id", id, "/protocols/")
        localized = protocol.dig("translations", "en") || {}
        protocol["eras_has_audit"] = %w[audit_tools_resources audit_people audit_reports audit_frequency_timing].any? do |field|
          value = localized[field]
          value.is_a?(String) && !value.strip.empty?
        end
        protocol["eras_pathway"] = build_pathway(id, relationships, measures, logics)
      end
    end

    def build_pathway(protocol_id, relationships, measures, logics)
      items = relationships.values.select { |relationship| relationship["protocol_id"].to_s == protocol_id.to_s }
      grouped = items.group_by do |relationship|
        measures.dig(relationship["process_measure_id"].to_s, "phase_of_care")
      end
      PHASES.filter_map do |phase, translation_key|
        phase_items = Array(grouped[phase]).sort_by do |relationship|
          measure = measures[relationship["process_measure_id"].to_s] || {}
          [measure["process_measure_number"].to_i, relationship["protocol_process_measure_letter"].to_s]
        end
        next if phase_items.empty?
        {
          "key" => phase,
          "translation_key" => translation_key,
          "measures" => phase_items.filter_map do |relationship|
            measure = measures[relationship["process_measure_id"].to_s]
            next unless measure
            localized = measure.dig("translations", "en") || {}
            logic = logics[relationship["protocol_process_measure_logic_id"].to_s]
            {
              "label" => localized["process_measure_label"],
              "description" => localized["process_measure_description"],
              "logic_description" => logic&.dig("translations", "en", "protocol_process_measure_logic_description")
            }
          end
        }
      end
    end

    def enrich_meetings(site, indexed)
      contributors = indexed.fetch("contributors", {})
      resources = indexed.fetch("resources", {})
      agendas = indexed.fetch("meeting_sessions", {})
      indexed.fetch("meetings", {}).each do |id, meeting|
        agenda = agendas[id]
        sessions = Array(agenda && agenda["sessions"])
        contributor_ids = Array(meeting["contributor_id"])
        sessions.each do |session|
          session["eras_contributors"] = coalesce_session_contributors(session, contributors)
          contributor_ids.concat(Array(session["contributors"]).filter_map { |item| item["contributor_id"] })
          session["eras_resources"] = Array(session["resource_id"]).filter_map { |value| resources[value.to_s] }
        end
        meeting["eras_sessions"] = sessions
        meeting["eras_resources"] = Array(meeting["resource_id"]).filter_map { |value| resources[value.to_s] }
        meeting["eras_contributors"] = contributor_ids.uniq.filter_map { |value| contributors[value.to_s] }
        meeting["eras_url"] = entity_url(site, "meetings", "meeting_id", id, "/meetings/")
      end
    end

    def coalesce_session_contributors(session, contributors)
      Array(session["contributors"]).each_with_object({}) do |relationship, output|
        id = relationship["contributor_id"].to_s
        output[id] ||= deep_copy(contributors[id] || {}).merge("eras_roles" => [])
        declared_role = relationship["role"]
        output[id]["eras_roles"] << SESSION_ROLE_KEYS.fetch(declared_role, declared_role)
      end.values
    end

    def enrich_guidelines(indexed)
      contributors = indexed.fetch("contributors", {})
      resources = indexed.fetch("resources", {})
      indexed.fetch("guidelines", {}).each_value do |guideline|
        guideline["eras_authors"] = Array(guideline["author_id"]).filter_map { |value| contributors[value.to_s] }
        guideline["eras_resources"] = Array(guideline["resource_id"]).filter_map { |value| resources[value.to_s] }
        guideline["eras_reference_keys"] = Array(guideline["publication_id"]).compact
      end
    end

    def enrich_publications(indexed)
      indexed.fetch("publications", {}).each_value do |publication|
        publication["eras_publication_type_key"] = "publication_type_#{publication['publication_type']}"
      end
    end

    def enrich_leadership(indexed)
      contributors = indexed.fetch("contributors", {})
      indexed.fetch("leader_history", {}).each_value do |assignment|
        assignment["eras_contributor"] = contributors[assignment["leader_id"].to_s]
      end
    end

    def decorate_entity_pages(site, indexed)
      documents = site.collections.values.flat_map(&:docs)
      (site.pages + documents).each do |page|
        if page.data["protocol_id"]
          entity = indexed.fetch("protocols", {})[page.data["protocol_id"].to_s]
          page.data["eras_entity"] = entity
          page.data["eras_reference_keys"] = entity && entity["eras_reference_keys"]
        elsif page.data["meeting_id"]
          page.data["eras_entity"] = indexed.fetch("meetings", {})[page.data["meeting_id"].to_s]
        end
      end
    end

    def entity_url(site, collection_name, id_key, id, fallback)
      collection = site.collections[collection_name]
      document = collection&.docs&.find { |candidate| candidate.data[id_key].to_s == id.to_s }
      document ? document.url : fallback
    end
  end
end
