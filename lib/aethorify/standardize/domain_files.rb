# frozen_string_literal: true

require_relative "../apply/file_entry"

module Aethorify
  module Standardize
    # Maps `contract.yml` domain file entries to applicator operations.
    module DomainFiles
      module_function

      # @param domain [Symbol]
      # @param document [Hash]
      # @return [Array<Operation>]
      def operations(domain, document: Contract::DOCUMENT)
        validate(domain)
        entries(domain, document:).map { |entry| build_operation(entry, domain) }
      end

      # @param domain [Symbol]
      # @param document [Hash]
      # @return [Array<Hash>]
      def entries(domain, document: Contract::DOCUMENT)
        validate(domain)
        Array(document.fetch(domain).fetch(:files))
      end

      def validate(domain)
        return if Contract::FILE_DOMAINS.include?(domain)

        raise ArgumentError, "unknown domain: #{domain}"
      end
      private_class_method :validate

      def build_operation(entry, domain)
        Apply::FileEntry.new(
          relative_path: entry.fetch(:path),
          kind: :file,
          source: File.join(domain.to_s, entry.fetch(:source)),
          force_policy: entry.fetch(:force).to_sym
        )
      end
      private_class_method :build_operation
    end
  end
end
