# frozen_string_literal: true

require_relative "templates"

module Aethorify
  module Standardize
    # Inputs for a standardize apply: app root, apply vs dry-run, ERB vars, templates root.
    ApplyContext = Data.define(:root, :mode, :vars, :templates_root) do
      APPLY = :apply
      DRY_RUN = :dry_run

      # @param root [String]
      # @param mode [Symbol] +:apply+ or +:dry_run+
      # @param vars [Hash]
      # @param templates_root [String]
      def initialize(root:, mode: APPLY, vars: {}, templates_root: Templates::ROOT)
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
