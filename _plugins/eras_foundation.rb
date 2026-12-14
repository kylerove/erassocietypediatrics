# frozen_string_literal: true

require_relative "../lib/eras_site/foundation"

module ErasSite
  module JekyllFoundationPlugin
    module_function

    def enabled?(site)
      settings = site.config["eras_foundation"]
      !settings.is_a?(Hash) || settings.fetch("enabled", true) != false
    end

    def validate(site)
      return unless enabled?(site)

      result = Foundation.validate!(
        source: site.source,
        config: site.config,
        build_time: site.respond_to?(:time) ? site.time : Time.now
      )
      site.instance_variable_set(:@eras_foundation_result, result)
      result
    rescue ValidationError => error
      Jekyll.logger.error("ERAS foundation:", error.message)
      raise Jekyll::Errors::FatalException, error.message
    end

    MANAGED_ASSET_SOURCES = {
      "resources" => ["file_path"],
      "contributors" => ["profile_image_path"],
      "institutions" => %w[logo_path logo_mark_path]
    }.freeze
    MANAGED_ASSET_PREFIXES = %w[
      assets/resources/
      assets/images/contributors/
      assets/images/institutions/
    ].freeze

    def publish(result, site)
      return unless result

      site.data["entities"] = result.published_indexes
      site.data["derived"] ||= {}
      site.data["derived"]["contributor_relationships"] = result.contributor_relationships
      gate_entity_documents(site, result)
      published_paths = MANAGED_ASSET_SOURCES.each_with_object({}) do |(type, fields), allowed|
        result.published_indexes.fetch(type, {}).each_value do |record|
          fields.each do |field|
            path = record[field]
            next unless path
            allowed[path] = true
            if field == "profile_image_path" && path.start_with?("assets/images/contributors/")
              derivative = path.sub("assets/images/contributors/", "assets/images/contributors/600/")
              allowed[derivative] = true
            end
          end
        end
      end
      site.static_files.delete_if do |file|
        relative = file.relative_path.delete_prefix("/")
        MANAGED_ASSET_PREFIXES.any? { |prefix| relative.start_with?(prefix) } &&
          !published_paths.key?(relative)
      end
    end

    def gate_entity_documents(site, result)
      { "protocols" => "protocol_id", "meetings" => "meeting_id" }.each do |collection_name, id_key|
        collection = site.collections[collection_name]
        next unless collection
        collection.docs.delete_if do |document|
          document.data.key?(id_key) && !result.entity_page_publishable?(document.data)
        end
      end

      site.pages.delete_if do |page|
        (page.data.key?("protocol_id") || page.data.key?("meeting_id")) &&
          !result.entity_page_publishable?(page.data)
      end
    end
  end
end

Jekyll::Hooks.register :site, :after_init do |site|
  next unless ErasSite::JekyllFoundationPlugin.enabled?(site)
  ErasSite::JekyllFoundationPlugin.validate(site)
  site.instance_variable_set(:@eras_foundation_skip_next_reset, true)
end

Jekyll::Hooks.register :site, :after_reset do |site|
  next unless ErasSite::JekyllFoundationPlugin.enabled?(site)
  if site.instance_variable_get(:@eras_foundation_skip_next_reset)
    site.instance_variable_set(:@eras_foundation_skip_next_reset, false)
  else
    ErasSite::JekyllFoundationPlugin.validate(site)
  end
end

Jekyll::Hooks.register :site, :post_read do |site|
  result = site.instance_variable_get(:@eras_foundation_result)
  ErasSite::JekyllFoundationPlugin.publish(result, site)
end
