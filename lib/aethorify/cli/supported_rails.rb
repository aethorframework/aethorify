# frozen_string_literal: true

require_relative "rails_cli"
require_relative "../standardize/lockfile_versions"
require_relative "../version"

module Aethorify
  module CLI
    # Checks that an existing app runs a Rails inside {CLI::RailsCli::REQUIREMENT}, the versions the
    # templates of `init` are written for. The version comes from `railties` in Gemfile.lock; an app
    # without one (not bundled yet) is not checked.
    class SupportedRails
      LOCKFILE = "Gemfile.lock"
      REQUIREMENT = Gem::Requirement.new(CLI::RailsCli::REQUIREMENT)

      # @param root [String] the app directory
      def initialize(root)
        @lockfile = File.join(root, LOCKFILE)
      end

      # @return [String, nil] why the app's Rails is not supported, nil when it is or is unknown
      def problem
        version = locked_version
        return unless version
        return if REQUIREMENT.satisfied_by?(Gem::Version.new(version))

        "Rails #{version} is not supported: aethorify #{VERSION} needs Rails #{CLI::RailsCli::REQUIREMENT}"
      end

      private

      def locked_version
        return unless File.file?(@lockfile)

        Standardize::LockfileVersions.parse(File.read(@lockfile))[CLI::RailsCli::GEM_NAME]
      end
    end
  end
end
