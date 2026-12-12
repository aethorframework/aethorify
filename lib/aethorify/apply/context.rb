# frozen_string_literal: true

module Aethorify
  module Apply
    # Inputs for an apply: app root, apply vs dry-run, ERB vars.
    Context = Data.define(:root, :mode, :vars) do
      APPLY = :apply
      DRY_RUN = :dry_run

      # @param root [String]
      # @param mode [Symbol] +:apply+ or +:dry_run+
      # @param vars [Hash]
      def initialize(root:, mode: APPLY, vars: {})
        super
      end

      # @return [Boolean]
      def dry_run?
        mode == DRY_RUN
      end

      # @return [void]
      def persist
        yield unless dry_run?
      end
    end
  end
end
