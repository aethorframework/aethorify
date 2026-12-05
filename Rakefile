# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

require "rubocop/rake_task"

RuboCop::RakeTask.new

task default: %i[spec rubocop]

desc "Bump gem version (X.Y.Z|patch|minor|major) and refresh CHANGELOG/README"
task :bump, [:target] do |_task, args|
  require_relative "lib/aethorify/bump"
  target = args[:target] or abort "usage: rake bump[X.Y.Z|patch|minor|major] (RELEASE=1 to commit then release)"
  release = ENV["RELEASE"] == "1"
  result = Aethorify::Bump.call(target, release: release)
  puts "Bumped #{result[:from]} → #{result[:to]}"
  result[:paths].each { |path| puts "  updated #{path}" }
  puts "Released #{result[:tag]}" if result[:released]
end

desc "Tag current VERSION and push origin main + tag (bin/release)"
task :release do
  require_relative "lib/aethorify/release"
  result = Aethorify::Release.call
  puts "Released #{result[:tag]} (VERSION #{result[:version]})"
end
