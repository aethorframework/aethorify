# frozen_string_literal: true

module Aethorify
  module Apply
    # Per-path result of one standardize operation.
    PathOutcome = Data.define(:relative_path, :status, :reason) do
      STATUSES = %i[skipped changed failed unsafe].freeze

      # @param relative_path [String]
      # @param status [Symbol]
      # @param reason [Symbol, nil]
      def initialize(relative_path:, status:, reason: nil)
        super
      end

      # @return [String, nil]
      def failure_message
        return unless %i[failed unsafe].include?(status)

        "#{status} #{relative_path}: #{reason}"
      end

      # @param changed_label [String] e.g. "Updated" or "Would update"
      # @param removed_label [String] e.g. "Removed" or "Would remove"
      # @return [Array(String, String), nil]
      def verbose_message(changed_label:, removed_label: "Removed")
        case status
        when :changed then ["ok", "#{reason == :removed ? removed_label : changed_label} #{relative_path}"]
        when :skipped then ["skip", "Unchanged #{relative_path}"]
        end
      end

      # @return [Hash] the path and what `init` does to it, for a machine-readable dry run
      def to_change
        {
          path: relative_path,
          action: reason == :removed ? "remove" : "update",
        }
      end

      class << self
        # @param relative_path [String]
        # @return [PathOutcome]
        def skipped(relative_path)
          new(relative_path:, status: :skipped)
        end

        # @param relative_path [String]
        # @return [PathOutcome]
        def changed(relative_path)
          new(relative_path:, status: :changed)
        end

        # A file the step deleted: a change, reported as a removal.
        #
        # @param relative_path [String]
        # @return [PathOutcome]
        def removed(relative_path)
          new(relative_path:, status: :changed, reason: :removed)
        end

        # @param relative_path [String]
        # @param status [Symbol]
        # @param reason [Symbol]
        # @return [PathOutcome]
        def blocked(relative_path, status, reason)
          new(relative_path:, status:, reason:)
        end
      end
    end
  end
end
