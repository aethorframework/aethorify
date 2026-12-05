# frozen_string_literal: true

require_relative "lockfile_versions"

module Aethorify
  module Standardize
    # Parses `bundle outdated --parseable` lines into gem => newest version.
    class OutdatedVersions
      LINE = /\A(\S+) \(newest ([^,]+), installed/

      class << self
        # @param stdout [String]
        # @return [Hash{String => String}]
        def parse(stdout)
          stdout.to_s.each_line.with_object({}) do |line, versions|
            name, version = parse_line(line)
            versions[name] = version if name && version
          end
        end

        private

        def parse_line(line)
          match = line.match(LINE)
          return unless match

          name, newest = match.captures
          [name, LockfileVersions.normalize_version(newest)]
        end
      end
    end
  end
end
