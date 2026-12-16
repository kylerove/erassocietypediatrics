# frozen_string_literal: true

require "jekyll"
require "date"
require "digest"
require "time"

module ErasSite
  class PresentationGenerator < Jekyll::Generator
    safe true
    priority :highest

    TIMEZONE_ENV_MUTEX = Mutex.new

    PHASES = {
      "preop" => "preoperative",
      "intraop" => "intraoperative",
      "postop" => "postoperative",
      "home" => "home_phase"
    }.freeze
    SESSION_ROLE_KEYS = {
      "other" => "meeting_contributor"
    }.freeze
    MIME_LABELS = {
      "application/pdf" => "PDF",
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" => "DOCX",
      "application/msword" => "DOC",
      "application/vnd.openxmlformats-officedocument.presentationml.presentation" => "PPTX",
      "application/zip" => "ZIP",
      "text/plain" => "TXT",
      "text/html" => "Web"
    }.freeze
    MIME_ICONS = {
      "application/pdf" => ["fa-solid fa-file-pdf", "pdf"],
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" => ["fa-solid fa-file-word", "word"],
      "application/msword" => ["fa-solid fa-file-word", "word"],
      "application/vnd.openxmlformats-officedocument.presentationml.presentation" => ["fa-solid fa-file-powerpoint", "powerpoint"],
      "application/zip" => ["fa-solid fa-file-zipper", "zip"],
      "text/plain" => ["fa-solid fa-file-lines", "text"],
      "text/html" => ["fa-solid fa-arrow-up-right-from-square", "link"]
    }.freeze
    VIDEO_URL_PATTERN = %r{\Ahttps?://(?:www\.|m\.)?(?:youtube\.com|youtu\.be|vimeo\.com)/}i.freeze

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
      enrich_leadership(site, indexed)
      sort_presented_records(published)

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
        portrait = contributor["profile_image_path"]
        if portrait&.start_with?("assets/images/contributors/") && site.respond_to?(:in_source_dir)
          source_portrait = site.in_source_dir(portrait)
          if File.file?(source_portrait)
            contributor["eras_portrait_hash"] = Digest::SHA256.file(source_portrait).hexdigest[0, 8]
          end
          derivative = portrait.sub("assets/images/contributors/", "assets/images/contributors/600/")
          if File.file?(site.in_source_dir(derivative))
            contributor["eras_portrait_1x"] = derivative
          end
        end
      end
    end

    def enrich_resources(indexed)
      contributors = indexed.fetch("contributors", {})
      institutions = indexed.fetch("institutions", {})
      indexed.fetch("resources", {}).each_value do |resource|
        authors = Array(resource["author_id"]).filter_map { |id| contributors[id.to_s] }
        insts = Array(resource["institution_id"]).filter_map { |id| institutions[id.to_s] }
        resource["eras_authors"] = authors
        resource["eras_institutions"] = insts
        ext_label = resource["file_path"] && File.extname(resource["file_path"]).delete_prefix(".").upcase
        if resource["external_url"]&.match?(VIDEO_URL_PATTERN)
          resource["eras_file_label"] = "Video"
          resource["eras_file_icon"] = "fa-solid fa-circle-play"
          resource["eras_file_kind"] = "video"
        else
          resource["eras_file_label"] = MIME_LABELS.fetch(resource["file_type"].to_s, ext_label.to_s.empty? ? resource["file_type"].to_s : ext_label)
          icon, kind = MIME_ICONS.fetch(resource["file_type"].to_s, ["fa-solid fa-file", "file"])
          resource["eras_file_icon"] = icon
          resource["eras_file_kind"] = kind
        end
        attribution_parts = authors.map { |a| a["display_name"] }
        attribution_parts.concat(insts.map { |i| i["name"] }) if attribution_parts.empty?
        resource["eras_attribution"] = attribution_parts.join(", ")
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
            logic = logics[relationship["protocol_process_measure_logic_id"].to_s]
            {
              "process_measure_id" => measure["process_measure_id"],
              "process_measure_number" => measure["process_measure_number"],
              "phase_of_care" => measure["phase_of_care"],
              "translations" => deep_copy(measure["translations"] || {}),
              "logic_translations" => deep_copy(logic&.fetch("translations", {}) || {})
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
        all_resource_ids = (Array(meeting["resource_id"]) + sessions.flat_map { |s| Array(s["resource_id"]) }).uniq
        meeting["eras_resources"] = all_resource_ids.filter_map { |value| resources[value.to_s] }
        meeting["eras_contributors"] = contributor_ids.uniq.filter_map { |value| contributors[value.to_s] }
        meeting["eras_url"] = entity_url(site, "meetings", "meeting_id", id, "/meetings/")
        starts_at = meeting_start_time(meeting["datetime"], meeting["timezone"])
        meeting["eras_starts_at_epoch"] = starts_at.to_i
        meeting["eras_timing"] = starts_at >= site_build_time(site) ? "future" : "past"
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
        publication["eras_reference_keys"] = [publication["eras_id"].to_s]
        publication["eras_anchor_id"] = "publication-#{publication['eras_id'].to_s.b.unpack1('H*')}"
        publication["eras_url"] = "/publications/##{publication['eras_anchor_id']}"
      end
    end

    def sort_presented_records(published)
      phase_order = PHASES.keys.each_with_index.to_h
      published.fetch("process_measures", []).sort_by! do |measure|
        [phase_order.fetch(measure["phase_of_care"], 99), measure["process_measure_number"].to_i, measure["process_measure_id"].to_i]
      end
      interleave_protocols_by_institution!(published.fetch("protocols", []))
      published.fetch("publications", []).sort_by! do |publication|
        [publication["rank"].to_i, publication["eras_id"].to_s]
      end
      published.fetch("guidelines", []).sort_by! do |guideline|
        [-guideline["year"].to_i, guideline["eras_id"].to_i]
      end
      published.fetch("meetings", []).sort_by! do |meeting|
        epoch = meeting.fetch("eras_starts_at_epoch")
        meeting["eras_timing"] == "future" ? [0, epoch] : [1, -epoch]
      end
      published.fetch("leader_history", []).reject! { |assignment| assignment["eras_state"] == "future" }
      published.fetch("leader_history", []).sort_by! do |assignment|
        if assignment["eras_state"] == "current"
          [0, assignment["position_order"].to_i, assignment["term_order"].to_i, assignment["eras_id"].to_i]
        else
          starts_jd = Date.iso8601(assignment.fetch("term_start")).jd
          [1, -starts_jd, assignment["position_order"].to_i, assignment["eras_id"].to_i]
        end
      end
      published["past_leadership_terms"] = group_past_leadership_terms(published.fetch("leader_history", []))
    end

    def group_past_leadership_terms(leader_history)
      past = leader_history.select { |assignment| assignment["eras_state"] == "past" }
      grouped = past.group_by { |assignment| [assignment["term_start"], assignment["term_end"]] }.values
      grouped.each_with_index.map do |assignments, index|
        first = assignments.first
        {
          "term_start" => first["term_start"],
          "term_end" => first["term_end"],
          "year_span" => first["eras_year_span"],
          "term_order" => first["term_order"],
          "is_most_recent" => index.zero?,
          "is_founding" => grouped.length > 1 && index == grouped.length - 1,
          "assignments" => assignments
        }
      end
    end

    def interleave_protocols_by_institution!(protocols)
      return if protocols.length <= 1

      buckets = protocols.group_by do |protocol|
        ids = Array(protocol["institution_id"])
        ids.length > 1 ? [0, 0] : [1, ids.first.to_i]
      end
      ordered_groups = buckets.sort_by { |key, _| key }.map do |_, list|
        list.sort_by { |protocol| protocol["protocol_id"].to_i }
      end
      interleaved = []
      until ordered_groups.empty?
        ordered_groups.each { |group| interleaved << group.shift unless group.empty? }
        ordered_groups.reject!(&:empty?)
      end
      protocols.replace(interleaved)
    end

    def meeting_start_time(value, timezone)
      parts = Date._strptime(value.to_s, "%Y-%m-%d %H:%M")
      TIMEZONE_ENV_MUTEX.synchronize do
        previous_exists = ENV.key?("TZ")
        previous_value = ENV["TZ"]
        begin
          ENV["TZ"] = timezone.to_s
          Time.local(parts.fetch(:year), parts.fetch(:mon), parts.fetch(:mday), parts.fetch(:hour), parts.fetch(:min))
        ensure
          previous_exists ? ENV["TZ"] = previous_value : ENV.delete("TZ")
        end
      end
    end

    def site_build_time(site)
      value = site.respond_to?(:time) && site.time ? site.time : Time.now
      value.respond_to?(:to_time) ? value.to_time : Time.parse(value.to_s)
    end

    def enrich_leadership(site, indexed)
      contributors = indexed.fetch("contributors", {})
      build_date = site_build_date(site)
      indexed.fetch("leader_history", {}).each_value do |assignment|
        assignment["eras_contributor"] = contributors[assignment["leader_id"].to_s]
        starts = Date.iso8601(assignment.fetch("term_start"))
        ending = assignment["term_end"] && Date.iso8601(assignment["term_end"])
        assignment["eras_year_span"] = format_year_span(starts, ending)
        assignment["eras_state"] = if starts > build_date
                                       "future"
                                     elsif ending && ending < build_date
                                       "past"
                                     else
                                       "current"
                                     end
      end
    end

    def format_year_span(starts, ending)
      return "#{starts.year}–Present" unless ending
      return starts.year.to_s if starts.year == ending.year

      "#{starts.year}–#{ending.year}"
    end

    def site_build_date(site)
      result = site.instance_variable_get(:@eras_foundation_result)
      return result.build_date if result && result.respond_to?(:build_date)

      timezone = if site.respond_to?(:config) && site.config
                   site.config.fetch("timezone", "America/Denver")
                 else
                   "America/Denver"
                 end
      TIMEZONE_ENV_MUTEX.synchronize do
        previous_exists = ENV.key?("TZ")
        previous_value = ENV["TZ"]
        begin
          ENV["TZ"] = timezone.to_s
          Time.at(site_build_time(site).to_f).localtime.to_date
        ensure
          previous_exists ? ENV["TZ"] = previous_value : ENV.delete("TZ")
        end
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
