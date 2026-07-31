# frozen_string_literal: true

require_relative "test_helper"
require "bibtex"
require "csv"
require "digest"
require "yaml"

class ContentRegressionTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  PROTOCOL_START_DATES = {
    1 => "2022-09-01",
    2 => "2020-11-13",
    3 => "2020-11-13",
    4 => "2021-01-01",
    5 => "2026-01-14",
    6 => "2026-01-14",
    7 => "2020-02-26",
    8 => "2014-04-01",
    9 => "2018-11-01",
    10 => "2025-05-01",
    11 => "2018-11-01",
    12 => "2019-11-01",
    13 => "2026-09-01",
    14 => "2023-05-05"
  }.freeze

  PROTOCOL_RESOURCES = {
    1 => [1, 15, 16, 19, 23, 24, 25, 47, 59],
    2 => [2, 15, 16, 19, 20, 21, 22, 51, 58],
    3 => [3, 15, 16, 19, 20, 21, 22, 50, 58],
    4 => [4, 15, 16, 19, 34, 35, 48, 57],
    5 => [5, 15, 16, 19, 46],
    6 => [6, 15, 16, 19, 45],
    7 => [7, 15, 16, 19, 36, 37, 38, 39, 40, 41, 44],
    8 => [8, 15, 16, 17, 18, 19, 53, 56, 60],
    9 => [9, 15, 16, 17, 18, 19, 52, 55, 60],
    10 => [10, 15, 16, 17, 18, 19, 54, 55, 60],
    11 => [11, 15, 16, 19, 30, 31, 32, 33, 49, 55, 60],
    12 => [12, 15, 16, 26, 27, 28, 29, 42],
    13 => [14, 15, 16, 19],
    14 => [13, 15, 16, 19, 43]
  }.freeze

  AUDIT_PEOPLE = "Surgeons, anesthesiologists, perioperative nurses, and clinic nurses."
  AUDIT_REPORTS = "An automated EHR report includes case counts, case counts by surgeon and by anesthesiologist, length of stay, opioid usage, balancing measures, and process-measure audit and adherence data."
  POSTOP_ORDER_SET_RESOURCES = {
    55 => {
      path: "assets/resources/urology_non_reconstruction_upper_tract_endoscopy_oncology_postop_order_set.pdf",
      title: "Urology Non-Reconstruction, Upper Tract Endoscopy, and Oncology Postoperative Order Set",
      sha256: "60abafbf78d2b657b0977abf55bbf230a5499f711ec501c072aec0f49e3fd6f2"
    },
    56 => {
      path: "assets/resources/urology_reconstruction_postop_order_set.pdf",
      title: "Urology Reconstruction Postoperative Order Set",
      sha256: "d864f9e547e4726ffd2c07d1394319b3e97210ca70bbec39ffc6ebf42b7a1c66"
    }
  }.freeze
  ANESTHESIA_GUIDE_RESOURCES = {
    57 => {
      author_ids: [2, 10],
      path: "assets/resources/anesthetic_guidelines_pediatric_adolescent_gynecology_2020.docx",
      date: "2020-03-01",
      title: "Anesthetic Guidelines for Pediatric and Adolescent Gynecology (March 2020)",
      sha256: "f629dac091ac4d7cb83f561937643cb5e631d621907170cfd509a2edce6275ee"
    },
    58 => {
      author_ids: [2, 9],
      path: "assets/resources/anesthetic_guidelines_plastic_surgery_2021.docx",
      date: "2021-05-06",
      title: "Plastic Surgery ERAS Anesthetic Guidelines (May 2021)",
      sha256: "b74c4f817f358009e4ad09db9ee94abe26074aa1060f5cd532c29ecff3585693"
    },
    59 => {
      author_ids: [2, 7],
      path: "assets/resources/anesthetic_guidelines_microtia_2022.docx",
      date: "2022-08-18",
      title: "Anesthetic Guidelines for ERAS Patients with Microtia (2022)",
      sha256: "40ca9ebdd04b8d7a3c42ba4568b18682d7ae69a12f40f02bfa27afa5a89e8c00"
    },
    60 => {
      author_ids: [2, 1],
      path: "assets/resources/anesthetic_guidelines_urology_2025.docx",
      date: "2025-07-03",
      title: "Anesthetic Guidelines for ERAS in Urologic Patients (2025)",
      sha256: "2ea720fa1a846cd45b1665a52177da090638a516c9351e75878adba62bec684a"
    }
  }.freeze
  MEETING_PRESENTATION_RESOURCES = {
    61 => {
      session_id: "m2-s02",
      url: "https://ce.childrenscolorado.org/sites/default/files/media/2022-07/Session%201_Patient%20Reported%20Outcome%20Measures_Zee.pdf",
      title: "Patient Reported Outcome Measures: How to Integrate Into Practice — Rebecca Zee Presentation Slides"
    },
    62 => {
      session_id: "m2-s03",
      url: "https://ce.childrenscolorado.org/sites/default/files/media/2022-07/Session%202_ERAS%20for%20Abulatory%20Surgery_Childress.pdf",
      title: "ERAS for Ambulatory Surgery — Krista Childress Presentation Slides"
    },
    63 => {
      session_id: "m2-s04",
      url: "https://ce.childrenscolorado.org/sites/default/files/media/2022-07/Session%203_Financial%20Impact%20of%20ERAS_Scott.pdf",
      title: "Financial Impact of ERAS Implementation — Michael Scott Presentation Slides"
    },
    64 => {
      session_id: "m2-s07",
      url: "https://ce.childrenscolorado.org/sites/default/files/media/2022-07/Session%204_Developing%20ERAS%20Guidelines%20for%20Peds%20Surgery_Brindle.pdf",
      title: "Developing ERAS Guidelines for Pediatric Surgery — Mary Brindle Presentation Slides"
    },
    65 => {
      session_id: "m2-s15",
      url: "https://ce.childrenscolorado.org/sites/default/files/media/2022-07/Session%208_ERAS%20and%20Data%20Science_Gort.pdf",
      title: "ERAS and Data Science: How to Practically Make It Work — Wendy Gort Presentation Slides"
    }
  }.freeze

  def test_protocol_dates_resources_and_audit_fields_match_owner_intake
    protocols = records("_data/protocols", "protocol_id")

    assert_equal PROTOCOL_START_DATES.keys, protocols.keys.sort
    PROTOCOL_START_DATES.each do |id, start_date|
      protocol = protocols.fetch(id)
      assert_equal start_date, protocol.fetch("start_date"), "protocol #{id} start date"
      assert_equal PROTOCOL_RESOURCES.fetch(id), protocol.fetch("resource_id"), "protocol #{id} resources"
      assert_equal AUDIT_PEOPLE, protocol.dig("translations", "en", "audit_people"), "protocol #{id} audit people"
      assert_equal AUDIT_REPORTS, protocol.dig("translations", "en", "audit_reports"), "protocol #{id} audit reports"
      assert_equal "Quarterly", protocol.dig("translations", "en", "audit_frequency_timing"), "protocol #{id} audit frequency"
    end

    assert_equal 1, protocols.fetch(12).fetch("resource_id").count { |id| [19, 29].include?(id) }
    refute_includes protocols.fetch(12).fetch("resource_id"), 19
  end

  def test_rachel_anthony_is_a_chco_bariatric_surgery_champion
    contributor = yaml("_data/contributors/contributor-39.yml")
    assert_equal 39, contributor.fetch("contributor_id")
    assert_equal "Rachel Anthony", contributor.fetch("display_name")
    assert_equal "CPNP, CBN", contributor.fetch("credentials")
    assert_equal [1], contributor.fetch("institution_id")
    assert_equal "rachel.anthony@childrenscolorado.org", contributor.fetch("email")
    assert_equal "Pediatric and Bariatric Surgery", contributor.dig("translations", "en", "specialty")
    assert_equal "APPROVED", contributor.fetch("approved")
    assert_equal 1, contributor.fetch("reviewer_id")
    assert_equal "2026-07-30", contributor.fetch("review_date")

    protocol = yaml("_data/protocols/protocol-12.yml")
    assert_equal [15, 39], protocol.fetch("surgery_champion_id")
    assert_equal "NOT APPROVED", protocol.fetch("approved")
    assert_nil protocol.fetch("reviewer_id")
    assert_nil protocol.fetch("review_date")
  end

  def test_requested_protocol_references_resolve_to_exact_pubmed_ids
    protocols = records("_data/protocols", "protocol_id")
    bibliography = BibTeX.open(File.join(ROOT, "_references/references.bib"))
    pmids = bibliography.entries.values.to_h { |entry| [entry.key, entry[:pmid]&.to_s] }

    requested = {
      8 => {
        "rove2018reconstructive" => "29398586",
        "han2021anesthetic" => "33161476",
        "hecht2021opioid" => "33229228",
        "rove2020pursue" => "33234633",
        "strine2024pursue" => "38212167"
      },
      11 => {
        "mansfield2025neuroblastoma" => "40781829",
        "mansfield2025ports" => "39520824",
        "mansfield2024ports" => "38840973"
      },
      12 => {
        "derderian2020bariatric" => "32238290"
      }
    }

    requested.each do |protocol_id, references|
      references.each do |citekey, pmid|
        assert_includes protocols.fetch(protocol_id).fetch("publication_id"), citekey
        assert_equal pmid, pmids.fetch(citekey)
      end
    end
  end

  def test_postop_order_set_resources_match_owner_files
    resources = records("_data/resources", "resource_id")

    POSTOP_ORDER_SET_RESOURCES.each do |resource_id, expected|
      resource = resources.fetch(resource_id)
      assert_equal [], resource.fetch("author_id")
      assert_equal [1], resource.fetch("institution_id")
      assert_equal expected.fetch(:path), resource.fetch("file_path")
      assert_equal "application/pdf", resource.fetch("file_type")
      assert_equal "2026-07-28", resource.fetch("author_date")
      assert_equal expected.fetch(:title), resource.dig("translations", "en", "title")
      assert_equal "APPROVED", resource.fetch("approved")
      assert_equal 1, resource.fetch("reviewer_id")
      assert_equal "2026-07-28", resource.fetch("review_date")
      assert_equal expected.fetch(:sha256), Digest::SHA256.file(File.join(ROOT, expected.fetch(:path))).hexdigest
    end
  end

  def test_anesthesia_guide_resources_match_owner_files_and_owner_approval
    resources = records("_data/resources", "resource_id")

    ANESTHESIA_GUIDE_RESOURCES.each do |resource_id, expected|
      resource = resources.fetch(resource_id)
      assert_equal expected.fetch(:author_ids), resource.fetch("author_id")
      assert_equal [1], resource.fetch("institution_id")
      assert_equal expected.fetch(:path), resource.fetch("file_path")
      assert_equal(
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        resource.fetch("file_type")
      )
      assert_equal expected.fetch(:date), resource.fetch("author_date")
      assert_equal expected.fetch(:title), resource.dig("translations", "en", "title")
      assert_equal "APPROVED", resource.fetch("approved")
      assert_equal 1, resource.fetch("reviewer_id")
      assert_equal "2026-07-30", resource.fetch("review_date")
      assert_equal expected.fetch(:sha256), Digest::SHA256.file(File.join(ROOT, expected.fetch(:path))).hexdigest
    end
  end

  def test_virtual_meeting_presentations_link_to_official_external_resources
    resources = records("_data/resources", "resource_id")
    sessions = yaml("_data/meeting_sessions/meeting-2.yml").fetch("sessions").to_h do |session|
      [session.fetch("session_id"), session]
    end

    MEETING_PRESENTATION_RESOURCES.each do |resource_id, expected|
      resource = resources.fetch(resource_id)
      assert_equal expected.fetch(:url), resource.fetch("external_url")
      refute resource.key?("file_path")
      assert_equal "application/pdf", resource.fetch("file_type")
      assert_equal "2022-06-17", resource.fetch("author_date")
      assert_equal expected.fetch(:title), resource.dig("translations", "en", "title")
      assert_equal "NOT APPROVED", resource.fetch("approved")
      assert_nil resource.fetch("reviewer_id")
      assert_nil resource.fetch("review_date")
      assert_equal [resource_id], sessions.fetch(expected.fetch(:session_id)).fetch("resource_id")
    end

    agenda = yaml("_data/meeting_sessions/meeting-2.yml")
    assert_equal "NOT APPROVED", agenda.fetch("approved")
    assert_nil agenda.fetch("reviewer_id")
    assert_nil agenda.fetch("review_date")
  end

  def test_owner_approval_batches_are_complete
    assert_approval_batch("_data/resources", "resource_id", 1..56, "2026-07-28", allow_extra: true)
    assert_approval_batch("_data/process_measures", "process_measure_id", 1..35)
    assert_approval_batch("_data/protocol_process_measures", "protocol_process_measure_id", 1..324)
    assert_approval_batch(
      "_data/protocol_process_measures_logic",
      "protocol_process_measure_logic_id",
      1..99
    )
  end

  def test_current_leader_portraits_use_preferred_four_by_three_masters
    contributors = records("_data/contributors", "contributor_id")
    expected = {
      1 => "assets/images/contributors/kyle-rove.jpg",
      2 => "assets/images/contributors/megan-brockel.jpg",
      3 => "assets/images/contributors/mehul-raval.jpg"
    }

    expected.each do |contributor_id, relative_path|
      assert_equal relative_path, contributors.fetch(contributor_id).fetch("profile_image_path")
      image = ErasSite::ImageInspector.inspect(File.join(ROOT, relative_path))
      assert image.bitmap?
      assert_equal 1200, image.width
      assert_equal 900, image.height
    end
  end

  def test_researched_contributor_portraits_match_the_provenance_ledger
    contributors = records("_data/contributors", "contributor_id")
    ledger = CSV.read(
      File.join(ROOT, "docs/research/contributor_images/profile_image_sources.csv"),
      headers: true
    )
    ingested = ledger.select { |row| row.fetch("status") == "ingested" }
    unresolved = ledger.select do |row|
      row.fetch("status") == "no_usable_official_portrait_found"
    end

    assert_equal 32, ingested.length
    ingested.each do |row|
      contributor_id = Integer(row.fetch("contributor_id"), 10)
      relative_path = row.fetch("output_path")
      assert_equal relative_path, contributors.fetch(contributor_id).fetch("profile_image_path")

      absolute_path = File.join(ROOT, relative_path)
      image = ErasSite::ImageInspector.inspect(absolute_path)
      assert image.bitmap?
      assert_equal row.fetch("output_dimensions"), "#{image.width}x#{image.height}"
      assert_equal image.width * 3, image.height * 4
      assert_equal row.fetch("output_sha256"), Digest::SHA256.file(absolute_path).hexdigest
    end

    assert_equal [24, 31, 32, 33], unresolved.map { |row| Integer(row.fetch("contributor_id"), 10) }
    unresolved.each do |row|
      contributor = contributors.fetch(Integer(row.fetch("contributor_id"), 10))
      refute contributor.key?("profile_image_path")
    end
  end

  def test_meeting_8_parent_title_and_ordered_roster
    meeting = yaml("_data/meetings/meeting-8.yml")
    assert_equal "ANESTHESIOLOGY® 2021 Annual Meeting", meeting.dig("translations", "en", "parent_meeting")

    sessions = yaml("_data/meeting_sessions/meeting-8.yml").fetch("sessions")
    roster = sessions.map do |session|
      contributor = session.fetch("contributors").fetch(0)
      [session.fetch("session_id"), contributor.fetch("contributor_id"), contributor.fetch("role")]
    end

    assert_equal(
      [
        ["m8-s01", 34, "moderator"],
        ["m8-s04", 25, "speaker"],
        ["m8-s05", 2, "speaker"],
        ["m8-s06", 26, "speaker"],
        ["m8-s03", 5, "speaker"],
        ["m8-s02", 1, "speaker"]
      ],
      roster
    )
  end

  def test_meeting_3_key_speaker_relationships
    sessions = yaml("_data/meeting_sessions/meeting-3.yml").fetch("sessions").to_h do |session|
      relationships = Array(session["contributors"]).map do |contributor|
        [contributor.fetch("contributor_id"), contributor.fetch("role")]
      end
      [session.fetch("session_id"), relationships]
    end

    expected = {
      "m3-s04" => [[35, "speaker"]],
      "m3-s07" => [[36, "speaker"]],
      "m3-s10" => [[35, "speaker"]],
      "m3-s11" => [[37, "speaker"]],
      "m3-s12" => [[38, "speaker"]],
      "m3-s13" => [[1, "moderator"], [3, "panelist"], [37, "panelist"], [38, "panelist"]],
      "m3-s17" => [[3, "moderator"], [1, "panelist"], [2, "panelist"], [29, "panelist"]]
    }

    expected.each { |session_id, relationships| assert_equal relationships, sessions.fetch(session_id) }

    contributors = records("_data/contributors", "contributor_id")
    assert_equal(
      {
        35 => "Yvonne Y. Chan",
        36 => "Paul A. Merguerian",
        37 => "Christian M. Taylor",
        38 => "Martin L. Blakely"
      },
      contributors.slice(35, 36, 37, 38).transform_values { |record| record.fetch("display_name") }
    )
  end

  private

  def yaml(relative_path)
    YAML.safe_load(
      File.read(File.join(ROOT, relative_path)),
      permitted_classes: [Date, Time],
      aliases: false
    )
  end

  def records(directory, id_key)
    Dir[File.join(ROOT, directory, "*.yml")].map { |path| yaml(path.delete_prefix("#{ROOT}/")) }
                                           .sort_by { |record| record.fetch(id_key) }
                                           .to_h { |record| [record.fetch(id_key), record] }
  end

  def assert_approval_batch(directory, id_key, expected_range, review_date = "2026-07-27", allow_extra: false)
    batch = records(directory, id_key)
    expected_ids = expected_range.to_a
    if allow_extra
      assert_empty expected_ids - batch.keys
    else
      assert_equal expected_ids, batch.keys
    end
    expected_ids.each do |id|
      record = batch.fetch(id)
      assert_equal "APPROVED", record.fetch("approved")
      assert_equal 1, record.fetch("reviewer_id")
      assert_equal review_date, record.fetch("review_date")
    end
  end
end
