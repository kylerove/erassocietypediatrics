# frozen_string_literal: true

require "csv"
require "fileutils"
require "yaml"

source_directory = ARGV.fetch(0) do
  abort "usage: ruby scripts/import_milestone3_process_measures.rb SOURCE_DIRECTORY"
end

repository = File.expand_path("..", __dir__)
measure_directory = File.join(repository, "_data/process_measures")
logic_directory = File.join(repository, "_data/protocol_process_measures_logic")

measure_source = File.join(source_directory, "process_measures.csv")
logic_source = File.join(source_directory, "protocol_process_measures_logic.csv")

[measure_source, logic_source].each do |path|
  abort "missing source file: #{path}" unless File.file?(path)
end

def write_yaml(path, record)
  yaml = YAML.dump(record, line_width: -1)
             .sub(/\A---\n/, "")
             .sub(/^approved: NOT APPROVED$/, 'approved: "NOT APPROVED"')
             .sub(/^reviewer_id:$/, "reviewer_id: null")
             .sub(/^review_date:$/, "review_date: null")
  File.open(path, File::WRONLY | File::CREAT | File::EXCL, 0o644) { |file| file.write(yaml) }
end

measures = CSV.read(measure_source, headers: true)
logics = CSV.read(logic_source, headers: true)

abort "expected 31 normalized process measures, found #{measures.length}" unless measures.length == 31
abort "expected 99 normalized logic records, found #{logics.length}" unless logics.length == 99

FileUtils.mkdir_p(measure_directory)
FileUtils.mkdir_p(logic_directory)

measures.each_with_index do |row, index|
  source_number = Integer(row.fetch("process_measure_number"), 10)
  # The accepted schema requires a positive order. The normalized source's
  # postoperative sequence begins at 00, so shift that phase by one while
  # preserving its authored order; source IDs remain available in Git history.
  canonical_number = row.fetch("phase_of_care") == "postop" ? source_number + 1 : source_number
  record = {
    "process_measure_id" => index + 1,
    "process_measure_number" => canonical_number,
    "phase_of_care" => row.fetch("phase_of_care"),
    "translations" => {
      "en" => {
        "process_measure_label" => row.fetch("process_measure_label"),
        "process_measure_description" => row.fetch("process_measure_description")
      }
    },
    "approved" => "NOT APPROVED",
    "reviewer_id" => nil,
    "review_date" => nil
  }
  write_yaml(File.join(measure_directory, "process-measure-#{index + 1}.yml"), record)
end

other_measures = [
  [32, 8, "preop", "Additional institution-specific preoperative pathway element."],
  [33, 13, "intraop", "Additional institution-specific intraoperative pathway element."],
  [34, 12, "postop", "Additional institution-specific postoperative pathway element."],
  [35, 2, "home", "Additional institution-specific post-discharge pathway element."]
]

other_measures.each do |id, number, phase, description|
  record = {
    "process_measure_id" => id,
    "process_measure_number" => number,
    "phase_of_care" => phase,
    "translations" => {
      "en" => {
        "process_measure_label" => "Other",
        "process_measure_description" => description
      }
    },
    "approved" => "NOT APPROVED",
    "reviewer_id" => nil,
    "review_date" => nil
  }
  write_yaml(File.join(measure_directory, "process-measure-#{id}.yml"), record)
end

logics.each_with_index do |row, index|
  record = {
    "protocol_process_measure_logic_id" => index + 1,
    "translations" => {
      "en" => {
        "protocol_process_measure_logic_description" => row.fetch("protocol_process_measure_logic_description")
      }
    },
    "approved" => "NOT APPROVED",
    "reviewer_id" => nil,
    "review_date" => nil
  }
  write_yaml(File.join(logic_directory, "protocol-process-measure-logic-#{index + 1}.yml"), record)
end

puts "created #{measures.length + other_measures.length} process measures and #{logics.length} logic records"
