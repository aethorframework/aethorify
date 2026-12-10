# frozen_string_literal: true

require_relative "lockfile_versions"

module Aethorify
  module Standardize
    # Rewrites direct gem declarations to a pessimistic pin from resolved versions,
    # keeping the Gemfile pin's segment count (`~> 7.1` → `~> 8.0`, `"6.4.0"` → `~> 6.6.0`).
    # Lockfile versions are the baseline; +overrides+ win (e.g. `bundle outdated` newest).
    class GemfileRewriter
      GEM_LINE = /^(\s*)(gem\s+["']([^"']+)["'])(.*)$/
      # One version requirement string: `"~> 1.2"`, `">= 5.0"`, `"6.4.0"`, ... All of them are
      # removed when the line gets its new pin, so `">= 5.0"` does not linger next to `"~> 8.2"`.
      VERSION_CONSTRAINT = /
        ,\s*
        (["'])
        \s*(?:~>|>=|<=|!=|>|<|=)?\s*
        \d[\w.]*
        \1
      /x
      DEFAULT_SEGMENTS = 2

      class << self
        # @param gemfile [String]
        # @param lockfile [String]
        # @param overrides [Hash{String => String}]
        # @return [String]
        def apply(gemfile, lockfile, overrides: {})
          versions = LockfileVersions.parse(lockfile).merge(overrides)
          gemfile.each_line.map { |line| rewrite_line(line, versions) }.join
        end

        private

        def rewrite_line(line, versions)
          match = line.match(GEM_LINE)
          return line unless match

          build_rewritten_line(line, match, versions) || line
        end

        def build_rewritten_line(line, match, versions)
          _indent, _prefix, name, rest = match.captures
          constraint = constraint_for(name, rest, versions)
          return unless constraint
          return if git_or_path?(rest) || constraint_matches?(rest, constraint)

          assemble_line(match, constraint, line)
        end

        def constraint_for(name, rest, versions)
          version = versions[name]
          return unless version

          pessimistic_constraint(version, segments: segment_count(rest))
        end

        def assemble_line(match, constraint, line)
          indent, prefix, _name, rest = match.captures
          rest_without_version = rest.gsub(VERSION_CONSTRAINT, "")
          suffix = rest_without_version.strip.empty? ? "" : rest_without_version
          "#{indent}#{prefix}, \"#{constraint}\"#{suffix}#{line_end(line)}"
        end

        def git_or_path?(rest)
          rest.match?(/:\s*(git|path|github|branch|ref)\s*=>/) ||
            rest.match?(/\b(git|path|github|branch|ref):\s*/)
        end

        def segment_count(rest)
          digits = rest[/~>\s*([\d.]+)/, 1] || rest[/["']([\d.]+)["']/, 1]
          return DEFAULT_SEGMENTS unless digits

          [digits.split(".").size, 1].max
        end

        def pessimistic_constraint(version, segments:)
          parts = version.split(".").take_while { |part| part.match?(/\A\d+\z/) }
          return if parts.empty?

          "~> #{parts.take(segments).join('.')}"
        end

        def constraint_matches?(rest, constraint)
          match = rest.match(/~>\s*([\d.]+)/)
          return false unless match

          "~> #{match[1]}" == constraint
        end

        def line_end(line)
          line.end_with?("\n") ? "\n" : ""
        end
      end
    end
  end
end
