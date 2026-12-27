# frozen_string_literal: true

require "fileutils"

require_relative "file_history"
require_relative "path_outcome"

module Aethorify
  module Apply
    # Removes from an app the copies `init` used to write of files that now live in the gem (the
    # `retired` files of FileHistory): the generators, the JsonApi concern, OperationContext, the
    # JSON:API initializer and the specs of the bases. A copy goes when the gem owned it
    # (`convention`) or when it is a version an earlier aethorify wrote, so the app never changed it.
    # A changed copy stays and keeps working: the app's own class wins over the gem's.
    #
    # Run before an adapter writes its files.
    class LegacyCopies
      # A copy another file of the app may use: it stays while that file is one the app changed and it
      # still names the copy's constant (a version `init` wrote is rewritten without it).
      NEEDS = {
        "app/operations/operation_context.rb" => %w[app/operations/application_organizer.rb OperationContext],
        "spec/operations/operation_context_spec.rb" => %w[app/operations/application_organizer.rb OperationContext],
        # The start script of earlier versions, while a Dockerfile.dev the app changed still starts it.
        "bin/docker-entrypoint.dev" => %w[Dockerfile.dev docker-entrypoint.dev],
      }.freeze

      class << self
        # @param context [Context]
        # @param entries [Array<FileHistory::Entry>] the copies that may go
        # @return [Array<PathOutcome>] one per removed copy
        def remove(context, entries)
          new(context.root, context.vars).remove(context, entries)
        end

        # @param root [String]
        # @param entries [Array<FileHistory::Entry>]
        # @param vars [Hash] the app's template vars
        # @return [Boolean] whether the app still has copies to remove
        def pending?(root, entries, vars: {})
          new(root, vars).removable(entries).any?
        end
      end

      # @param root [String]
      # @param vars [Hash]
      def initialize(root, vars)
        @root = root
        @vars = vars
      end

      # @param context [Context] persists the removals, or not in a dry run
      # @param candidates [Array<FileHistory::Entry>]
      # @return [Array<PathOutcome>]
      def remove(context, candidates)
        removable(candidates).map do |path|
          context.persist { delete(path) }
          PathOutcome.removed(path)
        end
      end

      # @param candidates [Array<FileHistory::Entry>]
      # @return [Array<String>] the app paths of the copies to remove
      def removable(candidates)
        candidates.select { |entry| stale?(entry) }.map(&:path).select { |path| companion_gone?(path) }
      end

      private

      def stale?(entry)
        body = body_of(entry.path)
        body ? entry.stale?(body, @vars) : false
      end

      def companion_gone?(path)
        user, constant = NEEDS.fetch(path) { return true }
        body = body_of(user)
        return true unless body

        !body.include?(constant) || FileHistory.earlier?(user, body, vars: @vars)
      end

      def body_of(path)
        full = File.join(@root, path)
        File.read(full) if File.file?(full)
      end

      def delete(path)
        full = File.join(@root, path)
        FileUtils.rm_f(full)
        prune(File.dirname(full))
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
