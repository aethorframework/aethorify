# frozen_string_literal: true

require_relative "../standardize/contract"
require_relative "../standardize/domain_files"
require_relative "../standardize/legacy_copies"
require_relative "../standardize/ruby_pin"
require_relative "../standardize/template_history"

module Aethorify
  module CLI
    # Detects which init domains are still missing on a Rails checkout.
    module Presence
      FILE_DOMAINS = %i[hooks context docs deploy].freeze
      # Domains that are not ready while a gem they add is missing: `context` adds aethorify itself,
      # which an app an older aethorify set up does not have.
      GEM_DOMAINS = %i[context].freeze
      ALL = (%i[scaffold ruby] + FILE_DOMAINS).freeze

      module_function

      # @param root [String]
      # @param vars [Hash] the app's template vars, to recognise files an earlier aethorify wrote
      # @return [Array<Symbol>]
      def missing_domains(root, vars: {})
        core_gaps(root) + FILE_DOMAINS.reject { |domain| DomainCheck.new(root:, domain:, vars:).ready? }
      end

      def core_gaps(root)
        gaps = []
        gaps << :scaffold unless scaffold_ready?(root)
        gaps << :ruby unless ruby_ready?(root)
        gaps
      end
      private_class_method :core_gaps

      def scaffold_ready?(root)
        File.file?(File.join(root, "Dockerfile.dev"))
      end

      def ruby_ready?(root)
        gemfile = File.join(root, Standardize::Contract.gemfile)
        mise = File.join(root, Standardize::Contract.mise)
        return false unless File.file?(gemfile) && File.file?(mise)

        File.read(gemfile).match?(Standardize::RubyPin::Gemfile::EXISTING)
      end

      # Whether one file domain is ready: its files are there, none is a template version an earlier
      # aethorify wrote and the app never changed, the gems it adds are in the Gemfile, and no copy an
      # older aethorify wrote is left for it to remove.
      DomainCheck = Data.define(:root, :domain, :vars) do
        # @return [Boolean]
        def ready?
          files_current? && gems_declared? && !Standardize::LegacyCopies.pending?(root, domain)
        end

        private

        def files_current?
          Standardize::DomainFiles.operations(domain).all? { |operation| current?(operation) }
        end

        def current?(operation)
          path = File.join(root, operation.relative_path)
          File.file?(path) && !Standardize::TemplateHistory.earlier?(operation.source, File.read(path), vars:)
        end

        def gems_declared?
          return true unless GEM_DOMAINS.include?(domain)

          body = gemfile_body
          Standardize::Contract.context_gems(:default).all? do |name, _line|
            body.match?(/^\s*gem\s+["']#{Regexp.escape(name)}["']/)
          end
        end

        def gemfile_body
          gemfile = File.join(root, Standardize::Contract.gemfile)
          File.file?(gemfile) ? File.read(gemfile) : ""
        end
      end
    end
  end
end
