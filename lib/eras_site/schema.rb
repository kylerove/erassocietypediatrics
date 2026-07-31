# frozen_string_literal: true

module ErasSite
  EntitySchema = Struct.new(
    :key,
    :directory,
    :filename_pattern,
    :id_key,
    :known_keys,
    :required_keys,
    :translation_fields,
    keyword_init: true
  )

  module Schema
    APPROVAL_KEYS = %w[approved reviewer_id review_date].freeze

    PUBLICATION_TYPES = %w[
      randomized_controlled_trial
      nonrandomized_interventional_study
      prospective_cohort_study
      retrospective_cohort_study
      case_control_study
      cross_sectional_study
      case_report
      case_series
      implementation_study
      quality_improvement_study
      qualitative_study
      mixed_methods_study
      economic_evaluation
      systematic_review
      systematic_review_and_meta_analysis
      meta_analysis
      scoping_review
      narrative_review
      practice_guideline
      consensus_statement
      study_protocol
      commentary_or_editorial
      other
    ].freeze

    ORGANIZATION_TYPES = %w[
      academic_medical_center childrens_hospital hospital health_system
      medical_school university research_institute professional_society
      government_agency nonprofit_organization commercial_organization other
    ].freeze

    SESSION_TYPES = %w[
      introduction presentation oral_abstract panel discussion workshop break
      closing other
    ].freeze
    SESSION_ROLES = %w[speaker moderator panelist chair facilitator other].freeze
    PHASES = %w[preop intraop postop home].freeze
    ASSIGNMENT_MODELS = %w[opt-in opt-out].freeze

    TRANSLATION_FIELDS = {
      "protocols" => {
        "protocol_name" => :string_or_null,
        "protocol_specialty" => :string_or_null,
        "included_procedures" => :string_array,
        "case_identification" => :string_or_null,
        "description" => :string_or_null,
        "included_stakeholders" => :string_array,
        "audit_tools_resources" => :string_or_null,
        "audit_people" => :string_or_null,
        "audit_reports" => :string_or_null,
        "audit_frequency_timing" => :string_or_null,
        "barriers_continued_challenges" => :string_or_null,
        "solutions_implemented" => :string_or_null
      },
      "institutions" => { "short_name" => :string_or_null },
      "contributors" => { "specialty" => :string_or_null },
      "resources" => { "title" => :string_or_null },
      "guidelines" => { "title" => :string_or_null, "description" => :string_or_null },
      "meetings" => {
        "title" => :string_or_null,
        "parent_meeting" => :string_or_null
      },
      "publications" => {
        "population_and_design" => :string_or_null,
        "pediatric_eras_relevance" => :string_or_null,
        "why_selected" => :string_or_null,
        "limitations" => :string_or_null
      },
      "process_measures" => {
        "process_measure_label" => :string_or_null,
        "process_measure_description" => :string_or_null
      },
      "protocol_process_measures_logic" => {
        "protocol_process_measure_logic_description" => :string_or_null
      }
    }.freeze

    def self.entity(key, directory:, filename_pattern:, id_key:, keys:, required:, translations: nil)
      EntitySchema.new(
        key: key,
        directory: directory,
        filename_pattern: filename_pattern,
        id_key: id_key,
        known_keys: (keys + APPROVAL_KEYS).freeze,
        required_keys: (required + APPROVAL_KEYS).freeze,
        translation_fields: translations
      )
    end

    ENTITIES = [
      entity(
        "protocols",
        directory: "_data/protocols",
        filename_pattern: /\Aprotocol-([1-9][0-9]*)\.yml\z/,
        id_key: "protocol_id",
        keys: %w[protocol_id institution_id contraindications start_date last_revision_date assignment_model surgery_champion_id anesthesiology_champion_id resource_id publication_id translations],
        required: %w[protocol_id institution_id contraindications start_date last_revision_date assignment_model surgery_champion_id anesthesiology_champion_id resource_id publication_id translations],
        translations: TRANSLATION_FIELDS.fetch("protocols")
      ),
      entity(
        "protocol_process_measures",
        directory: "_data/protocol_process_measures",
        filename_pattern: /\Aprotocol-process-measure-([1-9][0-9]*)\.yml\z/,
        id_key: "protocol_process_measure_id",
        keys: %w[protocol_process_measure_id protocol_id process_measure_id protocol_process_measure_letter protocol_process_measure_logic_id],
        required: %w[protocol_process_measure_id protocol_id process_measure_id]
      ),
      entity(
        "process_measures",
        directory: "_data/process_measures",
        filename_pattern: /\Aprocess-measure-([1-9][0-9]*)\.yml\z/,
        id_key: "process_measure_id",
        keys: %w[process_measure_id process_measure_number phase_of_care translations],
        required: %w[process_measure_id process_measure_number phase_of_care translations],
        translations: TRANSLATION_FIELDS.fetch("process_measures")
      ),
      entity(
        "protocol_process_measures_logic",
        directory: "_data/protocol_process_measures_logic",
        filename_pattern: /\Aprotocol-process-measure-logic-([1-9][0-9]*)\.yml\z/,
        id_key: "protocol_process_measure_logic_id",
        keys: %w[protocol_process_measure_logic_id translations],
        required: %w[protocol_process_measure_logic_id translations],
        translations: TRANSLATION_FIELDS.fetch("protocol_process_measures_logic")
      ),
      entity(
        "contributors",
        directory: "_data/contributors",
        filename_pattern: /\Acontributor-([1-9][0-9]*)\.yml\z/,
        id_key: "contributor_id",
        keys: %w[contributor_id display_name given_name middle_name family_name credentials title institution_id profile_image_path email orcid professional_profile_url pubmed_url translations],
        required: %w[contributor_id display_name given_name family_name title institution_id translations],
        translations: TRANSLATION_FIELDS.fetch("contributors")
      ),
      entity(
        "leader_history",
        directory: "_data/leader_history",
        filename_pattern: /\Aleader-history-([1-9][0-9]*)\.yml\z/,
        id_key: "leader_history_id",
        keys: %w[leader_history_id leader_id position position_order term_order term_start term_end],
        required: %w[leader_history_id leader_id position position_order term_order term_start term_end]
      ),
      entity(
        "institutions",
        directory: "_data/institutions",
        filename_pattern: /\Ainstitution-([1-9][0-9]*)\.yml\z/,
        id_key: "institution_id",
        keys: %w[institution_id name organization_type website logo_path logo_mark_path city region country longitude latitude translations],
        required: %w[institution_id name organization_type city region country translations],
        translations: TRANSLATION_FIELDS.fetch("institutions")
      ),
      entity(
        "publications",
        directory: "_data/publications",
        filename_pattern: /\A([^\/]+)\.yml\z/,
        id_key: "publication_id",
        keys: %w[publication_id rank title year journal publication_type doi pmid pubmed_url pdf_url translations],
        required: %w[publication_id rank title year journal publication_type translations],
        translations: TRANSLATION_FIELDS.fetch("publications")
      ),
      entity(
        "guidelines",
        directory: "_data/guidelines",
        filename_pattern: /\Aguideline-([1-9][0-9]*)\.yml\z/,
        id_key: "guideline_id",
        keys: %w[guideline_id author_id year url resource_id publication_id translations],
        required: %w[guideline_id author_id year url resource_id translations],
        translations: TRANSLATION_FIELDS.fetch("guidelines")
      ),
      entity(
        "meetings",
        directory: "_data/meetings",
        filename_pattern: /\Ameeting-([1-9][0-9]*)\.yml\z/,
        id_key: "meeting_id",
        keys: %w[meeting_id location city region country datetime timezone contributor_id resource_id meeting_url translations],
        required: %w[meeting_id location city region country datetime timezone translations],
        translations: TRANSLATION_FIELDS.fetch("meetings")
      ),
      entity(
        "meeting_sessions",
        directory: "_data/meeting_sessions",
        filename_pattern: /\Ameeting-([1-9][0-9]*)\.yml\z/,
        id_key: "meeting_id",
        keys: %w[meeting_id sessions],
        required: %w[meeting_id sessions]
      ),
      entity(
        "resources",
        directory: "_data/resources",
        filename_pattern: /\Aresource-([1-9][0-9]*)\.yml\z/,
        id_key: "resource_id",
        keys: %w[resource_id author_id institution_id file_path external_url file_type author_date translations],
        required: %w[resource_id author_id institution_id file_type author_date translations],
        translations: TRANSLATION_FIELDS.fetch("resources")
      )
    ].freeze

    BY_KEY = ENTITIES.each_with_object({}) { |schema, memo| memo[schema.key] = schema }.freeze
  end
end
