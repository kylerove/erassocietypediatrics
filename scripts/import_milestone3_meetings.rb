# frozen_string_literal: true

require "csv"
require "fileutils"
require "yaml"

source_directory = File.expand_path(
  ARGV.fetch(0, File.join(__dir__, "..", "docs", "research", "meeting_intake"))
)
repository = File.expand_path("..", __dir__)
meeting_directory = File.join(repository, "_data", "meetings")
agenda_directory = File.join(repository, "_data", "meeting_sessions")
route_directory = File.join(repository, "_meetings")

meeting_source = File.join(source_directory, "meetings_review.csv")
agenda_source = File.join(source_directory, "agenda_sessions_review.csv")

[meeting_source, agenda_source].each do |path|
  abort "missing source file: #{path}" unless File.file?(path)
end

ROLE_OVERRIDES = {
  "m1-s15" => { 1 => "moderator", 2 => "panelist" },
  "m1-s16" => { 2 => "moderator" },
  "m2-s08" => { 4 => "moderator" },
  "m2-s12" => { 25 => "panelist", 26 => "panelist" },
  "m3-s13" => {
    1 => "moderator",
    3 => "panelist",
    39 => "panelist",
    37 => "panelist",
    38 => "panelist"
  },
  "m3-s17" => {
    1 => "panelist",
    2 => "panelist",
    3 => "moderator",
    29 => "panelist"
  },
  "m4-s04" => { 1 => "moderator", 2 => "panelist" },
  "m4-s09" => { 1 => "moderator", 2 => "panelist" },
  "m4-s14" => { 2 => "moderator", 30 => "panelist" },
  "m5-s01" => { 5 => "chair" },
  "m7-s13" => { 1 => "panelist", 2 => "panelist", 4 => "panelist" },
  "m8-s01" => { 34 => "moderator" }
}.freeze

def blank?(value)
  value.nil? || value.strip.empty?
end

def integer_list(value)
  return [] if blank?(value)

  value.split(";").map { |item| Integer(item, 10) }
end

def sentence(value)
  text = value.to_s.strip
  return nil if text.empty?

  text.match?(/[.!?]\z/) ? text : "#{text}."
end

def details_for(row)
  sentence(row["source_summary"])
end

def write_yaml(path, record)
  yaml = YAML.dump(record, line_width: -1)
             .sub(/\A---\n/, "")
             .gsub(/^(\s*(?:location|city|region|country|datetime|timezone|details|reviewer_id|review_date)):[ \t]*$/, '\\1: null')
             .sub(/^datetime: (.+)$/) { %(datetime: "#{Regexp.last_match(1)}") }
             .sub(/^approved: NOT APPROVED$/, 'approved: "NOT APPROVED"')
  File.open(path, File::WRONLY | File::CREAT | File::EXCL, 0o644) { |file| file.write(yaml) }
end

def write_route(path, record)
  yaml = YAML.dump(record, line_width: -1).sub(/\A---\n/, "")
  File.open(path, File::WRONLY | File::CREAT | File::EXCL, 0o644) do |file|
    file.write("---\n#{yaml}---\n")
  end
end

meetings = CSV.read(meeting_source, headers: true)
agenda = CSV.read(agenda_source, headers: true)

expected_ids = (1..8).to_a
meeting_ids = meetings.map { |row| Integer(row.fetch("meeting_id"), 10) }
abort "expected meeting IDs #{expected_ids.inspect}, found #{meeting_ids.inspect}" unless meeting_ids == expected_ids
abort "all meeting intake rows must remain PENDING" unless meetings.all? { |row| row["approval_status"] == "PENDING" }
abort "all agenda intake rows must remain PENDING" unless agenda.all? { |row| row["approval_status"] == "PENDING" }

agenda_ids = agenda.map { |row| row.fetch("session_id") }
duplicates = agenda_ids.group_by(&:itself).select { |_id, values| values.length > 1 }.keys
abort "duplicate agenda session IDs: #{duplicates.join(', ')}" unless duplicates.empty?

unknown_meeting_ids = agenda.map { |row| Integer(row.fetch("meeting_id"), 10) }.uniq - expected_ids
abort "agenda rows reference unknown meetings: #{unknown_meeting_ids.join(', ')}" unless unknown_meeting_ids.empty?

FileUtils.mkdir_p(meeting_directory)
FileUtils.mkdir_p(agenda_directory)
FileUtils.mkdir_p(route_directory)

meetings.each do |meeting_row|
  meeting_id = Integer(meeting_row.fetch("meeting_id"), 10)
  rows = agenda.select { |row| Integer(row.fetch("meeting_id"), 10) == meeting_id }

  meeting = {
    "meeting_id" => meeting_id,
    "location" => blank?(meeting_row["venue"]) ? nil : meeting_row.fetch("venue"),
    "city" => blank?(meeting_row["city"]) ? nil : meeting_row.fetch("city"),
    "region" => blank?(meeting_row["region"]) ? nil : meeting_row.fetch("region"),
    "country" => blank?(meeting_row["country"]) ? nil : meeting_row.fetch("country"),
    "datetime" => "#{meeting_row.fetch('date')} #{meeting_row.fetch('start_time_local')}",
    "timezone" => meeting_row.fetch("iana_timezone")
  }
  meeting_url = meeting_row["meeting_url"]
  meeting["meeting_url"] = meeting_url unless blank?(meeting_url)
  parent_meeting = meeting_row["parent_event_title"]
  meeting["translations"] = {
    "en" => {
      "title" => meeting_row.fetch("title"),
      "parent_meeting" => blank?(parent_meeting) ? nil : parent_meeting
    }
  }
  meeting["approved"] = "NOT APPROVED"
  meeting["reviewer_id"] = nil
  meeting["review_date"] = nil

  sessions = rows.map do |row|
    session_type = row.fetch("session_type")
    contributor_ids_for_session = integer_list(row["speaker_contributor_ids"])
    session = {
      "session_id" => row.fetch("session_id"),
      "session_type" => session_type,
      "date" => row.fetch("date")
    }
    session["start_time"] = row["start_time_local"] unless blank?(row["start_time_local"])
    session["end_time"] = row["end_time_local"] unless blank?(row["end_time_local"])
    session["track"] = row["track"] unless blank?(row["track"])
    location = row["room_location"]
    session["location"] = location unless blank?(location) || location == "NOT_STATED"
    unless contributor_ids_for_session.empty?
      overrides = ROLE_OVERRIDES.fetch(row.fetch("session_id"), {})
      default_role = session_type == "panel" ? "panelist" : "speaker"
      session["contributors"] = contributor_ids_for_session.map do |contributor_id|
        {
          "contributor_id" => contributor_id,
          "role" => overrides.fetch(contributor_id, default_role)
        }
      end
    end
    session["translations"] = {
      "en" => {
        "title" => row.fetch("title"),
        "details" => details_for(row)
      }
    }
    session
  end

  agenda_record = {
    "meeting_id" => meeting_id,
    "sessions" => sessions,
    "approved" => "NOT APPROVED",
    "reviewer_id" => nil,
    "review_date" => nil
  }

  route = {
    "layout" => "meeting",
    "title" => meeting_row.fetch("title"),
    "description" => "Agenda and source-linked meeting details for #{meeting_row.fetch('title')}.",
    "permalink" => "/meetings/#{meeting_row.fetch('slug')}/",
    "lang" => "en",
    "translation_key" => "meeting-#{meeting_id}",
    "meeting_id" => meeting_id,
    "breadcrumbs" => [
      { "title" => "Home", "permalink" => "/" },
      { "title" => "Meetings", "permalink" => "/meetings/" },
      { "title" => meeting_row.fetch("title"), "permalink" => "/meetings/#{meeting_row.fetch('slug')}/" }
    ],
    "toc" => true
  }

  write_yaml(File.join(meeting_directory, "meeting-#{meeting_id}.yml"), meeting)
  write_yaml(File.join(agenda_directory, "meeting-#{meeting_id}.yml"), agenda_record)
  write_route(File.join(route_directory, "meeting-#{meeting_id}-en.md"), route)
end

puts "created #{meetings.length} meetings, #{meetings.length} agendas, and #{meetings.length} meeting routes"
