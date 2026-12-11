# frozen_string_literal: true

require "digest"
require "fileutils"
require "yaml"

require_relative "path_outcome"

module Aethorify
  module Standardize
    # Removes from an app the copies `init` used to write of files that now live in the gem: the
    # generators, the base classes of operations and blueprints, the JsonApi concern and their specs.
    # A copy goes when the gem owned it (`convention`: the generators) or when it is one of the versions
    # `init` wrote (its SHA-256 is in legacy_copies.yml), so the app never changed it. A changed copy
    # stays and keeps working: the app's own class wins over the gem's.
    #
    # Run before a domain writes its files, so an unchanged `ApplicationOperation` is replaced by the
    # one that inherits from Aethorify::Operation.
    class LegacyCopies
      MANIFEST = File.expand_path("legacy_copies.yml", __dir__)
      # The app paths each domain of `init` cleans up.
      PREFIXES = {
        context: %w[app/operations/ spec/operations/],
        docs: %w[
          app/controllers/concerns/json_api.rb
          spec/controllers/concerns/json_api_spec.rb
          app/blueprints/application_blueprint.rb
          spec/blueprints/application_blueprint_spec.rb
          app/contracts/application_contract.rb
          config/initializers/json_api.rb
          lib/generators/aethor/
        ],
      }.freeze
      # A copy that only works next to another one: it goes only when that one is gone too.
      NEEDS = {
        "app/operations/operation_context.rb" => "app/operations/application_organizer.rb",
        "spec/operations/operation_context_spec.rb" => "app/operations/application_organizer.rb",
      }.freeze

      # One file `init` used to copy, with the digests of the versions it wrote.
      Copy = Data.define(:path, :force, :digests) do
        # @param prefixes [Array<String>]
        # @return [Boolean] whether the copy lives under one of them
        def under?(prefixes)
          prefixes.any? { |prefix| path.start_with?(prefix) }
        end

        # @param root [String]
        # @return [Boolean] whether the app has the file and it is the gem's to remove
        def stale?(root)
          full = File.join(root, path)
          File.file?(full) && (force == "convention" || digests.include?(Digest::SHA256.file(full).hexdigest))
        end
      end

      class << self
        # @param context [ApplyContext]
        # @param domain [Symbol] a key of PREFIXES
        # @return [Array<PathOutcome>] one per removed copy
        def remove(context, domain)
          new(context).remove(for_domain(domain))
        end

        # @param root [String]
        # @param domain [Symbol]
        # @return [Boolean] whether the app still has copies this domain removes
        def pending?(root, domain)
          for_domain(domain).any? { |copy| copy.stale?(root) }
        end

        # @return [Array<Copy>]
        def for_domain(domain)
          prefixes = PREFIXES.fetch(domain, [])
          copies.select { |copy| copy.under?(prefixes) }
        end

        # @return [Array<Copy>]
        def copies
          YAML.safe_load_file(MANIFEST).map do |path, entry|
            Copy.new(path:, force: entry.fetch("force"), digests: entry.fetch("sha256"))
          end
        end
      end

      # @param context [ApplyContext]
      def initialize(context)
        @context = context
        @root = context.root
      end

      # @param candidates [Array<Copy>]
      # @return [Array<PathOutcome>]
      def remove(candidates)
        removable(candidates).map do |path|
          delete(path)
          PathOutcome.removed(path)
        end
      end

      private

      # @return [Array<String>] the stale copies whose companions go too
      def removable(candidates)
        stale = candidates.select { |copy| copy.stale?(@root) }.map(&:path)
        stale.select { |path| removable?(path, stale) }
      end

      def removable?(path, stale)
        needed = NEEDS.fetch(path) { return true }
        stale.include?(needed) || !File.file?(File.join(@root, needed))
      end

      def delete(path)
        full = File.join(@root, path)
        @context.persist do
          FileUtils.rm_f(full)
          prune(File.dirname(full))
        end
      end

      # Removes the directories the copies leave empty, but never a top-level one (`lib`, `spec`).
      def prune(directory)
        parent = File.dirname(directory)
        return unless parent.start_with?("#{@root}/") && Dir.empty?(directory)

        Dir.rmdir(directory)
        prune(parent)
      end
    end
  end
end
