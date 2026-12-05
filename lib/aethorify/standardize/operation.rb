# frozen_string_literal: true

module Aethorify
  module Standardize
    # One managed-path apply instruction (file, symlink, or directory).
    Operation = Data.define(:relative_path, :kind, :source, :force_policy) do
      KINDS = %i[file symlink directory].freeze
      FORCE_POLICIES = %i[convention skip_existing].freeze

      # @param relative_path [String]
      # @param kind [Symbol]
      # @param source [String, nil] template key, absolute file, or symlink target
      # @param force_policy [Symbol]
      def initialize(relative_path:, kind:, source: nil, force_policy: :convention)
        super
      end
    end
  end
end
