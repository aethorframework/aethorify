# frozen_string_literal: true

require_relative "git_repo"
require_relative "process_runner"

module Aethorify
  # Tags the current VERSION (latest bump) and pushes main + tag to origin.
  # Triggers `.github/workflows/release.yml` when the tag is pushed.
  class Release
    # Raised when VERSION is missing/invalid or git preconditions fail.
    class Error < StandardError
    end

    SEMVER = /\A\d+\.\d+\.\d+\z/
    VERSION_PATH = "lib/aethorify/version.rb"

    class << self
      def call(root: Dir.pwd, runner: ProcessRunner)
        new(root: root, runner: runner).call
      end
    end

    def initialize(root:, runner: ProcessRunner)
      @root = File.expand_path(root)
      @git = GitRepo.new(root: @root, runner: runner)
    end

    # @return [Hash] `:version`, `:tag`
    def call
      publish_current_version
    rescue GitRepo::Error => error
      raise Error, error.message
    end

    private

    def publish_current_version
      version = current_version
      tag = "v#{version}"
      @git.assert_ready_for_tag(tag)
      @git.tag_and_push(tag)
      { version: version, tag: tag }
    end

    def current_version
      version = parse_version_file
      raise Error, "VERSION #{version.inspect} is not semver X.Y.Z" unless version.match?(SEMVER)

      version
    end

    def parse_version_file
      path = File.join(@root, VERSION_PATH)
      match = File.read(path).match(/VERSION = "([^"]+)"/)
      raise Error, "could not parse VERSION in #{path}" unless match

      match[1]
    end
  end
end
