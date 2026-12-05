# frozen_string_literal: true

module Aethorify
  module Standardize
    # Parses resolved gem versions from a Gemfile.lock body.
    class LockfileVersions
      SPEC_LINE = /^\s{4}(\S+)\s+\(([^)]+)\)\s*$/
      SECTION_BREAK = /\A(?:PLATFORMS|DEPENDENCIES|BUNDLED WITH)/

      # Walks Gemfile.lock GEM specs and collects resolved semver pins.
      class Scanner
        def initialize(body)
          @body = body
          @versions = {}
          @in_specs = false
        end

        attr_reader :versions

        def scan
          @body.each_line { |line| consume(line) }
          @versions
        end

        private

        def consume(line)
          @in_specs = true if line.start_with?("GEM")
          return finish if @in_specs && line.match?(SECTION_BREAK)

          store_spec_version(line) if @in_specs
        end

        def finish
          @in_specs = false
          @body = ""
        end

        def store_spec_version(line)
          match = line.match(SPEC_LINE)
          return unless match

          name, raw = match.captures
          version = LockfileVersions.normalize_version(raw)
          @versions[name] = version if version
        end
      end

      class << self
        # @param body [String]
        # @return [Hash{String => String}] gem name => resolved version
        def parse(body)
          Scanner.new(body).scan
        end

        # @param raw [String]
        # @return [String, nil]
        def normalize_version(raw)
          token = raw.split.first
          return unless token.match?(/\A\d+\.\d+/)

          token
        end
      end
    end
  end
end
