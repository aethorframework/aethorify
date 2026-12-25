# frozen_string_literal: true

require_relative "lib/aethorify/version"

Gem::Specification.new do |spec|
  spec.name = "aethorify"
  spec.version = Aethorify::VERSION
  spec.authors = ["Aethor Framework"]
  spec.email = ["dev@aethorframework.org"]

  spec.summary = "Set up and generate Rails API microservices for Aethor."
  spec.description = <<~DESC.tr("\n", " ").strip
    Prepares a Rails app as an Aethor microservice and generates its endpoints, operations and API
    documentation.
  DESC
  spec.homepage = "https://aethorframework.org/"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 4.0"

  # What ships: the tracked code and executable, and the documents Apache-2.0 asks to distribute.
  documents = %w[CHANGELOG.md LICENSE.txt NOTICE README.md TRADEMARKS.md]
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).select { |file| file.start_with?("lib/", "exe/") || documents.include?(file) }
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |file| File.basename(file) }
  spec.require_paths = ["lib"]

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/aethorframework/aethorify"
  spec.metadata["changelog_uri"] = "https://github.com/aethorframework/aethorify/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "https://github.com/aethorframework/aethorify/issues"
  spec.metadata["rubygems_mfa_required"] = "true"

  # Runtime dependencies: the command, and the base classes and generators an app gets with the gem.
  spec.add_dependency "aethor-cli-kit", "~> 0.1.2"
  spec.add_dependency "blueprinter", "~> 1.0"
  spec.add_dependency "dry-operation", "~> 1.0"
  spec.add_dependency "dry-validation", "~> 1.0"
  spec.add_dependency "json_schemer", "~> 2.0"
  spec.add_dependency "thor", "~> 1.5"
end
