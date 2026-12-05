# frozen_string_literal: true

require_relative "lib/aethorify/version"

Gem::Specification.new do |spec|
  spec.name = "aethorify"
  spec.version = Aethorify::VERSION
  spec.authors = ["Aethor Framework"]
  spec.email = ["dev@aethorframework.org"]

  spec.summary = "Turn a Rails app into an API microservice"
  spec.description = <<~DESC
    A Rails wrapper for API microservices. `aethorify new` runs `rails new` for an API service with
    PostgreSQL, and `aethorify init` adds the conventions to an existing Rails app: containers,
    RSpec with FactoryBot, quality hooks, JSON:API with Blueprinter and Dry::Validation, dry-operation,
    OpenAPI docs and CI. `aethorify g resource|entity|page|endpoint` extends Rails' generators with
    blueprints, contracts, rswag specs and, with `-o`, operations. `aethorify gems|actions
    update|upgrade` keeps gems and GitHub Actions pins current.
  DESC
  spec.homepage = "https://aethorframework.org/"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 4.0.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/aethorframework/aethorify"
  spec.metadata["changelog_uri"] = "https://github.com/aethorframework/aethorify/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  # Only what runs or must ship with the gem: the code, the executable, and the license and notice
  # files Apache-2.0 asks to distribute. Untracked files never ship.
  documents = %w[README.md CHANGELOG.md LICENSE.txt NOTICE THIRD_PARTY_LICENSES.md TRADEMARKS.md]
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).select do |f|
      f.start_with?("lib/", "exe/") || documents.include?(f)
    end
  end

  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "thor", "~> 1.5"
end
