# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

require "rubocop/rake_task"

RuboCop::RakeTask.new

task default: %i[spec rubocop]

desc "Bump gem version (X.Y.Z|patch|minor|major) and refresh CHANGELOG/README (bin/bump)"
task :bump, [:target] do |_task, args|
  require_relative "lib/aethorify/bump"
  target = args[:target] or abort "usage: rake bump[X.Y.Z|patch|minor|major]"
  result = Aethorify::Bump.call(target, root: __dir__)
  puts "Bumped #{result[:from]} → #{result[:to]}"
  result[:paths].each { |path| puts "  updated #{path}" }
end

desc "Record the earlier versions of the skip_existing templates (lib/aethorify/standardize/template_history.yml)"
task :template_history do
  ruby "script/template_history.rb"
end

desc "Build the gem and install it in tmp/sandbox, then run aethorify ARGS there (bin/sandbox)"
task :sandbox, [:args] do |_task, args|
  require "shellwords"
  require_relative "lib/aethorify/sandbox"
  ok = Aethorify::Sandbox.new(root: __dir__).call(Shellwords.split(args[:args].to_s))
  abort unless ok
end
