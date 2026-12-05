# frozen_string_literal: true

require_relative "destination"
require_relative "path_outcome"

module Aethorify
  module Standardize
    # Writes a computed file body through ApplyContext persist rules.
    class BodyApply
      class << self
        # @param context [ApplyContext]
        # @param relative_path [String]
        # @param body [String]
        # @return [PathOutcome]
        def call(context, relative_path, body)
          new(context, relative_path, body).call
        end
      end

      def initialize(context, relative_path, body)
        @context = context
        @relative_path = relative_path
        @body = body
        @destination = Destination.parse(context.root, relative_path)
      end

      # @return [PathOutcome]
      def call
        compute_blocked || persist_change
      end

      private

      def persist_change
        @context.persist { @destination.write_file(@body) }
        PathOutcome.changed(@relative_path)
      end

      def compute_blocked
        return @destination.failure_outcome unless @destination.valid?
        return PathOutcome.blocked(@relative_path, :unsafe, :nonempty_directory) if @destination.nonempty_directory?
        return PathOutcome.skipped(@relative_path) if @destination.same_file?(@body)

        nil
      end
    end
  end
end
