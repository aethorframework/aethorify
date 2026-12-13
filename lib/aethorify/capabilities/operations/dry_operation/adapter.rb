# frozen_string_literal: true

require_relative "../../adapter"

module Aethorify
  module Capabilities
    module Operations
      module DryOperation
        # The operations capability with dry-operation: the app's operation and organizer bases, which
        # inherit from the gem's (Aethorify::Operation, Aethorify::Organizer). It adds the aethorify gem
        # itself, which brings dry-operation, dry-validation and Blueprinter.
        class Adapter < Capabilities::Adapter
          MANIFEST = Manifest.load(__dir__)
          # One operation per action, with its spec (`aethor:endpoint -o`).
          ENDPOINT_PARTS = %i[operations].freeze

          # @return [Boolean] also false while the Gemfile lacks aethorify, as in an app an older
          #   aethorify set up
          def present?
            super && manifest.gems_declared?(app.read_or_empty(GEMFILE))
          end
        end
      end
    end
  end
end
