# frozen_string_literal: true

require "fileutils"
require "rake/testtask"

Rake::TestTask.new(:unit) do |task|
  task.libs << "lib"
  task.libs << "test"
  task.pattern = "test/**/*_test.rb"
  task.verbose = true
end

desc "Run deterministic R contributor-map tests"
task :map do
  map_test = "test/map/run-tests.R"
  sh "Rscript", map_test if File.file?(map_test)
end

desc "Build the static site into _site"
task :build do
  FileUtils.rm_rf("_site")
  sh "bundle", "exec", "jekyll", "build", "--trace"
end

desc "Verify generated HTML, internal assets, search, and publication boundaries"
task verify: :build do
  sh "ruby", "scripts/verify_build.rb", "_site"
end

desc "Run unit, map, build, and generated-site verification"
task test: [:unit, :map, :verify]

task default: :test
