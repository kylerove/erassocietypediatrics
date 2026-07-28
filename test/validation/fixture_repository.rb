# frozen_string_literal: true

require "zlib"

module FixtureRepository
  PNG_CACHE = {}

  def build_complete_repository
    write("_references/references.bib", <<~BIB)
      @article{paper1,
        title = {A pediatric ERAS paper},
        author = {Example, Author},
        journal = {Example Journal},
        year = {2026},
        doi = {10.0000/example},
        pmid = {12345678}
      }
    BIB
    write("_data/translations.yml", <<~YAML)
      - language: en
        home: Home
        protocols: Protocols
        references: References
    YAML
    write("index-en.md", <<~MARKDOWN)
      ---
      layout: home
      title: Home
      description: ERAS® Society Pediatrics foundation test home.
      permalink: /
      lang: en
      translation_key: home
      breadcrumbs:
        - title: Home
          permalink: /
      toc: false
      ---
    MARKDOWN

    write("assets/images/institutions/example.svg", "<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>\n")
    write("assets/images/institutions/example-mark.svg", "<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>\n")
    write("assets/images/contributors/reviewer.png", png_bytes(320, 240))
    write("assets/images/contributors/leader.png", png_bytes(960, 720))
    write("assets/resources/example.pdf", "%PDF-test\n")

    write("_data/institutions/institution-1.yml", <<~YAML)
      institution_id: 1
      name: Example Children's Hospital
      organization_type: childrens_hospital
      website: https://example.org/
      logo_path: assets/images/institutions/example.svg
      logo_mark_path: assets/images/institutions/example-mark.svg
      city: Aurora
      region: Colorado
      country: United States
      longitude: -104.8
      latitude: 39.7
      translations:
        en:
          short_name: ECH
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/contributors/contributor-1.yml", <<~YAML)
      contributor_id: 1
      display_name: Review Person
      given_name: Review
      middle_name: null
      family_name: Person
      credentials: MD
      title:
        - Physician
      institution_id:
        - 1
      profile_image_path: assets/images/contributors/reviewer.png
      email: reviewer@example.org
      orcid: null
      professional_profile_url: https://example.org/reviewer
      pubmed_url: null
      translations:
        en:
          specialty: Pediatrics
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/contributors/contributor-2.yml", <<~YAML)
      contributor_id: 2
      display_name: Leader Author
      given_name: Leader
      middle_name: null
      family_name: Author
      credentials: MD
      title:
        - Surgeon
      institution_id:
        - 1
      profile_image_path: assets/images/contributors/leader.png
      email: null
      orcid: null
      professional_profile_url: null
      pubmed_url: null
      translations:
        en:
          specialty: Pediatric surgery
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/contributors/contributor-3.yml", <<~YAML)
      contributor_id: 3
      display_name: Draft Person
      given_name: Draft
      family_name: Person
      title: []
      institution_id:
        - 1
      translations:
        en:
          specialty: null
      approved: "NOT APPROVED"
      reviewer_id: null
      review_date: null
    YAML

    write("_data/leader_history/leader-history-1.yml", <<~YAML)
      leader_history_id: 1
      leader_id: 2
      position: President
      position_order: 1
      term_order: 2
      term_start: "2020-01-01"
      term_end: "2021-12-31"
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML
    write("_data/leader_history/leader-history-2.yml", <<~YAML)
      leader_history_id: 2
      leader_id: 2
      position: President
      position_order: 1
      term_order: 1
      term_start: "2024-01-01"
      term_end: null
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/resources/resource-1.yml", <<~YAML)
      resource_id: 1
      author_id:
        - 2
      institution_id:
        - 1
      file_path: assets/resources/example.pdf
      file_type: application/pdf
      author_date: "2026-01-02"
      translations:
        en:
          title: Example resource
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/guidelines/guideline-1.yml", <<~YAML)
      guideline_id: 1
      author_id:
        - 2
      year: 2026
      url: null
      resource_id:
        - 1
      publication_id: paper1
      translations:
        en:
          title: Example guideline
          description: A test guideline description.
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/meetings/meeting-1.yml", <<~YAML)
      meeting_id: 1
      location: Congress venue
      city: Denver
      region: Colorado
      country: United States
      datetime: "2026-09-17 09:00"
      timezone: America/Denver
      contributor_id:
        - 2
      resource_id:
        - 1
      meeting_url: https://example.org/meeting
      translations:
        en:
          title: Example pediatric meeting
          parent_meeting: Example annual congress
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/meeting_sessions/meeting-1.yml", <<~YAML)
      meeting_id: 1
      sessions:
        - session_id: m1-s01
          session_type: presentation
          date: "2026-09-17"
          start_time: "09:00"
          end_time: "09:20"
          contributors:
            - contributor_id: 2
              role: speaker
            - contributor_id: 2
              role: chair
          resource_id:
            - 1
          translations:
            en:
              title: Evidence and implementation
              details: A source-faithful agenda detail.
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/publications/paper1.yml", <<~YAML)
      publication_id: paper1
      rank: 1
      title: A pediatric ERAS paper
      year: 2026
      journal: Example Journal
      publication_type: implementation_study
      doi: 10.0000/example
      pmid: "12345678"
      pubmed_url: https://pubmed.ncbi.nlm.nih.gov/12345678/
      pdf_url: null
      translations:
        en:
          population_and_design: Pediatric implementation study.
          pediatric_eras_relevance: Directly relevant to pediatric ERAS.
          why_selected: Useful implementation evidence.
          limitations: Single-site study.
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/protocols/protocol-1.yml", <<~YAML)
      protocol_id: 1
      institution_id:
        - 1
      contraindications: null
      start_date: "2024-01-01"
      last_revision_date: "2026-03-31"
      assignment_model: opt-out
      surgery_champion_id:
        - 2
      anesthesiology_champion_id:
        - 2
      resource_id:
        - 1
      publication_id:
        - paper1
      translations:
        en:
          protocol_name: Urology Non-Reconstruction
          protocol_specialty: Pediatric urology
          included_procedures:
            - Nephrectomy
          case_identification: Cases are found on the operative schedule.
          description: A source institution perioperative pathway.
          included_stakeholders:
            - Surgeons
          audit_tools_resources: Registry extracts.
          audit_people: Clinical champions.
          audit_reports: Quarterly report.
          audit_frequency_timing: Reviewed quarterly.
          barriers_continued_challenges: Manual case identification.
          solutions_implemented: Shared schedule definitions.
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/process_measures/process-measure-1.yml", <<~YAML)
      process_measure_id: 1
      process_measure_number: 1
      phase_of_care: preop
      translations:
        en:
          process_measure_label: Counsel about ERAS
          process_measure_description: Provide age-appropriate counseling.
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/protocol_process_measures_logic/protocol-process-measure-logic-1.yml", <<~YAML)
      protocol_process_measure_logic_id: 1
      translations:
        en:
          protocol_process_measure_logic_description: For eligible patients.
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/protocol_process_measures/protocol-process-measure-1.yml", <<~YAML)
      protocol_process_measure_id: 1
      protocol_id: 1
      process_measure_id: 1
      protocol_process_measure_letter: a
      protocol_process_measure_logic_id: 1
      approved: "APPROVED"
      reviewer_id: 1
      review_date: "2026-07-15"
    YAML

    write("_data/guidelines/guideline-2.yml", <<~YAML)
      guideline_id: 2
      author_id:
        - 1
      year: 2026
      url: https://example.org/draft-guideline
      resource_id: []
      publication_id: null
      translations:
        en:
          title: Draft guideline
          description: Draft content that must not produce a role.
      approved: "NOT APPROVED"
      reviewer_id: null
      review_date: null
    YAML
  end

  def png_bytes(width, height)
    PNG_CACHE[[width, height]] ||= begin
      signature = "\x89PNG\r\n\x1A\n".b
      ihdr = [width, height, 8, 6, 0, 0, 0].pack("NNC5")
      row = "\x00".b + ("\x00".b * width * 4)
      pixels = Zlib::Deflate.deflate(row * height)
      signature + png_chunk("IHDR", ihdr) + png_chunk("IDAT", pixels) + png_chunk("IEND", "".b)
    end
  end

  def png_chunk(type, data)
    type = type.b
    [data.bytesize].pack("N") + type + data + [Zlib.crc32(type + data)].pack("N")
  end
end
