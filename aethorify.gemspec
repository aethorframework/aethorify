# frozen_string_literal: true

require_relative "lib/aethorify/version"
require_relative "lib/aethorify/support/ruby_version"

ruby_version = Aethorify::Support::RubyVersion.read

Gem::Specification.new do |spec|
  spec.name = "aethorify"
  spec.version = Aethorify::VERSION
  spec.authors = ["Aethor Framework"]
  spec.email = ["dev@aethorframework.org"]

  spec.summary = "Rails wrapper for API microservices."
  spec.description = <<~DESC.tr("\n", " ").strip
    Rails wrapper for API microservices.
    Generator / initializer based on the Aethor Framework.
  DESC
  spec.homepage = "https://aethorframework.org/"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= #{ruby_version}"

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
