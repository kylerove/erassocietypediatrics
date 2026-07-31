# frozen_string_literal: true

require "csv"
require "fileutils"
require "yaml"
require_relative "../lib/eras_site/protocol_permalink"

SOURCE_PROTOCOLS = [
  {
    id: 1,
    slug: "microtia",
    source_id: "ent_microtia_eras",
    start_date: "2022-09-01",
    surgery_champion_ids: [7],
    anesthesiology_champion_ids: [2],
    publication_ids: [],
    relationship_count: 22
  },
  {
    id: 2,
    slug: "breast-operations",
    source_id: "plastic_surgery_breast_operations_eras",
    start_date: "2020-11-13",
    surgery_champion_ids: [8],
    anesthesiology_champion_ids: [9],
    publication_ids: [],
    relationship_count: 23
  },
  {
    id: 3,
    slug: "alveolar-bone-graft",
    source_id: "plastic_surgery_alveolar_bone_graft_eras",
    start_date: "2020-11-13",
    surgery_champion_ids: [8],
    anesthesiology_champion_ids: [9],
    publication_ids: [],
    relationship_count: 23
  },
  {
    id: 4,
    slug: "gynecology-abdominal",
    source_id: "gynecology_laparotomy_and_laparoscopy_eras",
    start_date: "2021-01-01",
    surgery_champion_ids: [10],
    anesthesiology_champion_ids: [2],
    publication_ids: [],
    relationship_count: 24
  },
  {
    id: 5,
    slug: "psarp-no-colostomy",
    source_id: "colorectal_psarp_no_colostomy",
    start_date: "2026-01-14",
    surgery_champion_ids: [11],
    anesthesiology_champion_ids: [2],
    publication_ids: ["short2018colorectal"],
    relationship_count: 26
  },
  {
    id: 6,
    slug: "psarp-colostomy",
    source_id: "colorectal_psarp_colostomy",
    start_date: "2026-01-14",
    surgery_champion_ids: [11],
    anesthesiology_champion_ids: [2],
    publication_ids: ["short2018colorectal"],
    relationship_count: 26
  },
  {
    id: 7,
    slug: "colostomy-takedown-malone",
    source_id: "colorectal_malone_and_colostomy_takedown_eras",
    start_date: "2020-02-26",
    surgery_champion_ids: [11],
    anesthesiology_champion_ids: [2],
    publication_ids: ["short2018colorectal"],
    relationship_count: 26
  },
  {
    id: 8,
    slug: "urologic-reconstruction",
    source_id: "urology_reconstruction_eras",
    start_date: "2014-04-01",
    surgery_champion_ids: [1],
    anesthesiology_champion_ids: [2],
    publication_ids: [
      "rove2018reconstructive",
      "han2021anesthetic",
      "hecht2021opioid",
      "rove2020pursue",
      "strine2024pursue",
      "cassaro2025urologicmeta"
    ],
    relationship_count: 27
  },
  {
    id: 9,
    slug: "urology-non-reconstruction",
    source_id: "urology_nonreconstruction_eras",
    start_date: "2018-11-01",
    surgery_champion_ids: [1],
    anesthesiology_champion_ids: [2],
    publication_ids: [],
    relationship_count: 27
  },
  {
    id: 10,
    slug: "upper-tract-endoscopy",
    source_id: "urology_upper_tract_endoscopy_eras",
    start_date: "2025-05-01",
    surgery_champion_ids: [12],
    anesthesiology_champion_ids: [2],
    publication_ids: [],
    relationship_count: 26
  },
  {
    id: 11,
    slug: "oncology-operations",
    source_id: "pediatric_oncology_eras",
    start_date: "2018-11-01",
    surgery_champion_ids: [13, 14],
    anesthesiology_champion_ids: [2],
    publication_ids: [
      "mansfield2025neuroblastoma",
      "mansfield2025ports",
      "mansfield2024ports"
    ],
    relationship_count: 25
  },
  {
    id: 12,
    slug: "bariatric-operations",
    source_id: "bariatric_eras",
    start_date: "2019-11-01",
    surgery_champion_ids: [15, 39],
    anesthesiology_champion_ids: [16],
    publication_ids: ["derderian2020bariatric"],
    relationship_count: 24
  },
  {
    id: 13,
    slug: "pectus",
    source_id: nil,
    start_date: "2026-09-01",
    surgery_champion_ids: [17],
    anesthesiology_champion_ids: [],
    publication_ids: [],
    relationship_count: 0
  },
  {
    id: 14,
    slug: "cardiac-operations",
    source_id: "cardiac_surgery_eras",
    start_date: "2023-05-05",
    surgery_champion_ids: [18],
    anesthesiology_champion_ids: [19],
    publication_ids: [],
    relationship_count: 25
  }
].freeze

PROTOCOL_FLYER_RESOURCE_IDS = {
  1 => 1,
  2 => 2,
  3 => 3,
  4 => 4,
  5 => 5,
  6 => 6,
  7 => 7,
  8 => 8,
  9 => 9,
  10 => 10,
  11 => 11,
  12 => 12,
  13 => 14,
  14 => 13
}.freeze
SHARED_PROTOCOL_RESOURCE_IDS = [15, 16].freeze
ADDITIONAL_PROTOCOL_RESOURCE_IDS = {
  8 => [17, 18],
  9 => [17, 18],
  10 => [17, 18]
}.freeze
PREOP_CHECKLIST_RESOURCE_ID = 19
PREOP_CHECKLIST_REPLACEMENT_RESOURCE_IDS = {
  12 => [29]
}.freeze
COLORECTAL_PROTOCOL_RESOURCE_IDS = {
  7 => [36, 37, 38, 39, 40, 41]
}.freeze
GYNECOLOGY_PROTOCOL_RESOURCE_IDS = {
  4 => [34, 35]
}.freeze
ENT_PROTOCOL_RESOURCE_IDS = {
  1 => [23, 24, 25]
}.freeze
PLASTICS_PROTOCOL_RESOURCE_IDS = {
  2 => [20, 21, 22],
  3 => [20, 21, 22]
}.freeze
BARIATRIC_PROTOCOL_RESOURCE_IDS = {
  12 => [26, 27, 28]
}.freeze
ONCOLOGY_PROTOCOL_RESOURCE_IDS = {
  11 => [30, 31, 32, 33]
}.freeze
PROTOCOL_AUDIT_REPORT_RESOURCE_IDS = {
  1 => [47],
  2 => [51],
  3 => [50],
  4 => [48],
  5 => [46],
  6 => [45],
  7 => [44],
  8 => [53],
  9 => [52],
  10 => [54],
  11 => [49],
  12 => [42],
  14 => [43]
}.freeze
POSTOP_ORDER_SET_RESOURCE_IDS = {
  8 => [56],
  9 => [55],
  10 => [55],
  11 => [55]
}.freeze
AUDIT_TOOLS_RESOURCES = "An automated EHR report.".freeze
AUDIT_PEOPLE = "Surgeons, anesthesiologists, perioperative nurses, and clinic nurses.".freeze
AUDIT_REPORT_DESCRIPTION = "An automated EHR report includes case counts, case counts by surgeon and by anesthesiologist, length of stay, opioid usage, balancing measures, and process-measure audit and adherence data.".freeze
AUDIT_FREQUENCY_TIMING = "Quarterly.".freeze

EXPLICIT_NULL_KEYS = %w[
  contraindications start_date last_revision_date audit_tools_resources
  audit_people audit_reports audit_frequency_timing
  barriers_continued_challenges solutions_implemented reviewer_id review_date
].freeze

source_directory = ARGV.fetch(0) do
  abort "usage: ruby scripts/import_milestone3_protocols.rb SOURCE_DIRECTORY"
end

repository = File.expand_path("..", __dir__)
applicability_path = File.join(repository, "docs/intake/protocol_applicability_review.csv")
narrative_path = File.join(repository, "docs/intake/protocol_narrative_review.csv")
measure_path = File.join(source_directory, "process_measures.csv")
logic_path = File.join(source_directory, "protocol_process_measures_logic.csv")
join_path = File.join(source_directory, "protocol_process_measures.csv")

[applicability_path, narrative_path, measure_path, logic_path, join_path].each do |path|
  abort "missing source file: #{path}" unless File.file?(path)
end

def index_rows(rows, key)
  rows.each_with_object({}) do |row, indexed|
    value = row.fetch(key)
    abort "blank #{key} in source data" if value.nil? || value.empty?
    abort "duplicate #{key} #{value.inspect} in source data" if indexed.key?(value)

    indexed[value] = row
  end
end

def canonical_id_map(rows, key)
  index_rows(rows, key).keys.each_with_index.to_h { |source_id, index| [source_id, index + 1] }
end

def explicit_yaml(record)
  YAML.dump(record, line_width: -1)
      .sub(/\A---\n/, "")
      .gsub(/^(\s*(?:#{EXPLICIT_NULL_KEYS.join('|')})):$/, '\\1: null')
      .sub(/^approved: NOT APPROVED$/, 'approved: "NOT APPROVED"')
end

def write_exclusive(path, content)
  File.open(path, File::WRONLY | File::CREAT | File::EXCL, 0o644) { |file| file.write(content) }
end

def verify_dependency(directory, filename_prefix, id_key, ids)
  ids.each do |id|
    path = File.join(directory, "#{filename_prefix}-#{id}.yml")
    abort "missing canonical dependency: #{path}" unless File.file?(path)

    record = YAML.safe_load(File.read(path), aliases: false)
    abort "#{path} has #{id_key}=#{record[id_key].inspect}, expected #{id}" unless record[id_key] == id
  end
end

applicability_rows = CSV.read(applicability_path, headers: true)
narrative_rows = CSV.read(narrative_path, headers: true)
measure_rows = CSV.read(measure_path, headers: true)
logic_rows = CSV.read(logic_path, headers: true)
join_rows = CSV.read(join_path, headers: true)

abort "expected 14 applicability rows, found #{applicability_rows.length}" unless applicability_rows.length == 14
abort "expected 14 narrative rows, found #{narrative_rows.length}" unless narrative_rows.length == 14
abort "expected 31 normalized process measures, found #{measure_rows.length}" unless measure_rows.length == 31
abort "expected 99 normalized logic records, found #{logic_rows.length}" unless logic_rows.length == 99

applicability_by_slug = index_rows(applicability_rows, "protocol_id")
narrative_by_slug = index_rows(narrative_rows, "protocol_id")
expected_slugs = SOURCE_PROTOCOLS.map { |spec| spec.fetch(:slug) }
abort "applicability slugs do not match the launch set" unless applicability_by_slug.keys.sort == expected_slugs.sort
abort "narrative slugs do not match the launch set" unless narrative_by_slug.keys.sort == expected_slugs.sort

measure_id_map = canonical_id_map(measure_rows, "process_measure_id")
logic_id_map = canonical_id_map(logic_rows, "protocol_process_measure_logic_id")
source_protocol_map = SOURCE_PROTOCOLS.filter_map do |spec|
  [spec.fetch(:source_id), spec.fetch(:id)] if spec.fetch(:source_id)
end.to_h

unexpected_protocols = join_rows.map { |row| row.fetch("protocol_id") }.uniq - source_protocol_map.keys - ["shadow_eras"]
abort "unexpected source protocols in joins: #{unexpected_protocols.join(', ')}" unless unexpected_protocols.empty?

launch_joins = join_rows.reject { |row| row.fetch("protocol_id") == "shadow_eras" }
abort "expected 324 launch relationships, found #{launch_joins.length}" unless launch_joins.length == 324

counts_by_source = launch_joins.each_with_object(Hash.new(0)) { |row, counts| counts[row.fetch("protocol_id")] += 1 }
SOURCE_PROTOCOLS.each do |spec|
  actual = spec.fetch(:source_id) ? counts_by_source.fetch(spec.fetch(:source_id), 0) : 0
  expected = spec.fetch(:relationship_count)
  abort "#{spec.fetch(:slug)} has #{actual} relationships, expected #{expected}" unless actual == expected
end

launch_joins.each do |row|
  source_measure_id = row.fetch("process_measure_id")
  source_logic_id = row.fetch("protocol_process_measure_logic_id")
  abort "unmapped process measure #{source_measure_id.inspect}" unless measure_id_map.key?(source_measure_id)
  abort "unmapped process-measure logic #{source_logic_id.inspect}" unless logic_id_map.key?(source_logic_id)
end

verify_dependency(
  File.join(repository, "_data/process_measures"),
  "process-measure",
  "process_measure_id",
  measure_id_map.values
)
verify_dependency(
  File.join(repository, "_data/protocol_process_measures_logic"),
  "protocol-process-measure-logic",
  "protocol_process_measure_logic_id",
  logic_id_map.values
)
verify_dependency(
  File.join(repository, "_data/resources"),
  "resource",
  "resource_id",
  (
    PROTOCOL_FLYER_RESOURCE_IDS.values +
    SHARED_PROTOCOL_RESOURCE_IDS +
    ADDITIONAL_PROTOCOL_RESOURCE_IDS.values.flatten +
    [PREOP_CHECKLIST_RESOURCE_ID] +
    PREOP_CHECKLIST_REPLACEMENT_RESOURCE_IDS.values.flatten +
    COLORECTAL_PROTOCOL_RESOURCE_IDS.values.flatten +
    GYNECOLOGY_PROTOCOL_RESOURCE_IDS.values.flatten +
    ENT_PROTOCOL_RESOURCE_IDS.values.flatten +
    PLASTICS_PROTOCOL_RESOURCE_IDS.values.flatten +
    BARIATRIC_PROTOCOL_RESOURCE_IDS.values.flatten +
    ONCOLOGY_PROTOCOL_RESOURCE_IDS.values.flatten +
    PROTOCOL_AUDIT_REPORT_RESOURCE_IDS.values.flatten +
    POSTOP_ORDER_SET_RESOURCE_IDS.values.flatten
  ).uniq
)

protocol_directory = File.join(repository, "_data/protocols")
join_directory = File.join(repository, "_data/protocol_process_measures")
route_directory = File.join(repository, "_protocols")
[protocol_directory, join_directory, route_directory].each { |directory| FileUtils.mkdir_p(directory) }

protocol_paths = SOURCE_PROTOCOLS.map { |spec| File.join(protocol_directory, "protocol-#{spec.fetch(:id)}.yml") }
route_paths = SOURCE_PROTOCOLS.map do |spec|
  File.join(route_directory, "#{spec.fetch(:id)}-#{spec.fetch(:slug)}-en.md")
end
join_paths = (1..launch_joins.length).map do |id|
  File.join(join_directory, "protocol-process-measure-#{id}.yml")
end
existing_paths = (protocol_paths + route_paths + join_paths).select { |path| File.exist?(path) }
abort "refusing to overwrite existing output: #{existing_paths.first}" unless existing_paths.empty?

SOURCE_PROTOCOLS.each do |spec|
  applicability = applicability_by_slug.fetch(spec.fetch(:slug))
  narrative = narrative_by_slug.fetch(spec.fetch(:slug))
  abort "#{spec.fetch(:slug)} does not resolve to institution 1" unless applicability.fetch("source_institution_id") == "1"
  abort "#{spec.fetch(:slug)} has an unexpected institution name" unless applicability.fetch("source_institution") == "Children's Hospital Colorado"
  abort "#{spec.fetch(:slug)} has non-empty candidate procedures" unless applicability["candidate_procedures_to_confirm"].nil?
  abort "#{spec.fetch(:slug)} does not have the reviewed `none` contraindication value" unless applicability.fetch("contraindications") == "none"
  abort "#{spec.fetch(:slug)} names disagree between intake files" unless narrative.fetch("protocol_name") == applicability.fetch("protocol_name")

  included_procedures = applicability.fetch("included_procedures_confirmed").split(/\s*;\s*/).reject(&:empty?)
  description = narrative.fetch("brief_description")
  abort "#{spec.fetch(:slug)} lacks a brief description" if description.nil? || description.empty?

  record = {
    "protocol_id" => spec.fetch(:id),
    "institution_id" => [1],
    "contraindications" => nil,
    "start_date" => spec.fetch(:start_date),
    "last_revision_date" => nil,
    "assignment_model" => "opt-in",
    "surgery_champion_id" => spec.fetch(:surgery_champion_ids),
    "anesthesiology_champion_id" => spec.fetch(:anesthesiology_champion_ids),
    "resource_id" => [
      PROTOCOL_FLYER_RESOURCE_IDS.fetch(spec.fetch(:id)),
      *SHARED_PROTOCOL_RESOURCE_IDS,
      *ADDITIONAL_PROTOCOL_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *(PREOP_CHECKLIST_REPLACEMENT_RESOURCE_IDS.key?(spec.fetch(:id)) ? [] : [PREOP_CHECKLIST_RESOURCE_ID]),
      *COLORECTAL_PROTOCOL_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *GYNECOLOGY_PROTOCOL_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *ENT_PROTOCOL_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *PLASTICS_PROTOCOL_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *BARIATRIC_PROTOCOL_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *ONCOLOGY_PROTOCOL_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *PREOP_CHECKLIST_REPLACEMENT_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *PROTOCOL_AUDIT_REPORT_RESOURCE_IDS.fetch(spec.fetch(:id), []),
      *POSTOP_ORDER_SET_RESOURCE_IDS.fetch(spec.fetch(:id), [])
    ],
    "publication_id" => spec.fetch(:publication_ids),
    "translations" => {
      "en" => {
        "protocol_name" => applicability.fetch("protocol_name"),
        "protocol_specialty" => applicability.fetch("specialty"),
        "included_procedures" => included_procedures,
        "case_identification" => applicability.fetch("case_identification_rule"),
        "description" => description,
        "included_stakeholders" => [],
        "audit_tools_resources" => AUDIT_TOOLS_RESOURCES,
        "audit_people" => AUDIT_PEOPLE,
        "audit_reports" => AUDIT_REPORT_DESCRIPTION,
        "audit_frequency_timing" => AUDIT_FREQUENCY_TIMING,
        "barriers_continued_challenges" => nil,
        "solutions_implemented" => nil
      }
    },
    "approved" => "NOT APPROVED",
    "reviewer_id" => nil,
    "review_date" => nil
  }
  write_exclusive(File.join(protocol_directory, "protocol-#{spec.fetch(:id)}.yml"), explicit_yaml(record))

  protocol_name = applicability.fetch("protocol_name")
  permalink = ErasSite::ProtocolPermalink.build(
    institution_names: ["CHCO"],
    specialty: applicability.fetch("specialty"),
    protocol_name: protocol_name
  )
  front_matter = {
    "layout" => "protocol",
    "title" => "#{protocol_name} ERAS Protocol (Children's Hospital Colorado)",
    "description" => description,
    "permalink" => permalink,
    "lang" => "en",
    "translation_key" => "protocol-#{spec.fetch(:id)}",
    "protocol_id" => spec.fetch(:id),
    "breadcrumbs" => [
      { "title" => "Home", "permalink" => "/" },
      { "title" => "Protocols", "permalink" => "/protocols/" },
      { "title" => "#{protocol_name} ERAS Protocol (CHCO)", "permalink" => permalink }
    ],
    "toc" => false
  }
  route = "---\n#{explicit_yaml(front_matter)}---\n"
  write_exclusive(File.join(route_directory, "#{spec.fetch(:id)}-#{spec.fetch(:slug)}-en.md"), route)
end

launch_joins.each_with_index do |row, index|
  record = {
    "protocol_process_measure_id" => index + 1,
    "protocol_id" => source_protocol_map.fetch(row.fetch("protocol_id")),
    "process_measure_id" => measure_id_map.fetch(row.fetch("process_measure_id")),
    "protocol_process_measure_letter" => row.fetch("protocol_process_measure_letter"),
    "protocol_process_measure_logic_id" => logic_id_map.fetch(row.fetch("protocol_process_measure_logic_id")),
    "approved" => "NOT APPROVED",
    "reviewer_id" => nil,
    "review_date" => nil
  }
  write_exclusive(File.join(join_directory, "protocol-process-measure-#{index + 1}.yml"), explicit_yaml(record))
end

puts "created #{SOURCE_PROTOCOLS.length} protocols, #{SOURCE_PROTOCOLS.length} routes, and #{launch_joins.length} protocol/process-measure relationships"
