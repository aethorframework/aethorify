# frozen_string_literal: true

require_relative "lockfile_versions"

module Aethorify
  module Standardize
    # Freezes the gems `init` adds: once Bundler has resolved the newest release inside the range the
    # contract allows (`~> 1.0`, or no version at all), each one gets a pessimistic pin on its resolved
    # minor (`~> 1.93`). The operator moves the pins with `aethorify gems update` or `gems upgrade`.
    # A line with any other version, chosen by the operator, or with a `git:` / `path:` source, is left
    # as it is.
    class GemfilePins
      GEM_LINE = /^(?<head>\s*gem\s+["'](?<name>[^"']+)["'])(?<rest>[^\n]*)$/
      VERSION = /\A\s*,\s*["'](?<version>[^"']*\d[^"']*)["']/
      SOURCE = /\b(?:git|path|github|branch|ref):/

      # One `gem` declaration: what precedes the options, the gem name, and the options.
      Declaration = Data.define(:head, :name, :rest) do
        # @param pins [Hash{String => String}] gem name => `~> MAJOR.MINOR` resolved by Bundler
        # @param catalog [Hash{String => String, nil}] gem name => the constraint `init` writes
        # @return [String, nil] the declaration pinned, nil when it stays as it is
        def pin_from(pins, catalog)
          pin = pins[name]
          pinned(pin) if pin && written_by_init?(catalog)
        end

        private

        # Whether the line still has what `init` wrote (the catalog range, or no version): the operator
        # has not chosen a version or a source for it.
        def written_by_init?(catalog)
          !rest.match?(SOURCE) && [nil, catalog[name]].include?(version)
        end

        def version
          rest[VERSION, :version]
        end

        def pinned(pin)
          %(#{head}, "#{pin}"#{rest.sub(VERSION, "")})
        end
      end

      # @param catalog [Hash{String => String, nil}] the gems to freeze, with the constraint `init`
      #   writes for each (nil when it writes none)
      def initialize(catalog)
        @catalog = catalog
      end

      # @param gemfile [String]
      # @param lockfile [String]
      # @return [String]
      def apply(gemfile, lockfile)
        pins = minor_pins(LockfileVersions.parse(lockfile))
        gemfile.gsub(GEM_LINE) { |line| pin_line(line, Regexp.last_match, pins) }
      end

      # Pins the Gemfile at +path+ in place.
      #
      # @param path [String]
      # @param lockfile [String] the body of its Gemfile.lock
      # @return [Boolean] whether the Gemfile changed
      def rewrite(path, lockfile)
        before = File.read(path)
        after = apply(before, lockfile)
        (after != before).tap { |changed| File.write(path, after) if changed }
      end

      private

      def pin_line(line, match, pins)
        Declaration.new(**match.named_captures(symbolize_names: true)).pin_from(pins, @catalog) || line
      end

      # @return [Hash{String => String}] gem name => `~> MAJOR.MINOR`, for the catalog gems resolved
      def minor_pins(versions)
        versions.slice(*@catalog.keys).filter_map do |name, version|
          major, minor = version.split(".")
          [name, "~> #{major}.#{minor}"] if minor
        end.to_h
      end
    end
  end
end
