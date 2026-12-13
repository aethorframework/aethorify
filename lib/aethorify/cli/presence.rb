# frozen_string_literal: true

require_relative "../apply/context"
require_relative "../capabilities"

module Aethorify
  module CLI
    # Detects which capabilities a Rails checkout does not have yet (Capabilities::Adapter#present?).
    module Presence
      module_function

      # @param root [String]
      # @param vars [Hash] the app's template vars, to recognise files an earlier aethorify wrote
      # @return [Array<String>] the labels of the default adapters still to apply (`quality/rspec_rubocop`)
      def missing(root, vars: {})
        context = Apply::Context.new(root:, mode: :dry_run, vars:)
        Capabilities.defaults(context).reject(&:present?).map(&:label)
      end
    end
  end
end
