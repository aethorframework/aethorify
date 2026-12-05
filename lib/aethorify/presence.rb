# frozen_string_literal: true

require_relative "standardize/contract"
require_relative "standardize/domain_files"
require_relative "standardize/ruby_pin"

module Aethorify
  # Detects which init domains are still missing on a Rails checkout.
  module Presence
    FILE_DOMAINS = %i[hooks context docs deploy].freeze
    ALL = (%i[scaffold ruby] + FILE_DOMAINS).freeze

    module_function

    # @param root [String]
    # @return [Array<Symbol>]
    def missing_domains(root)
      core_gaps(root) + file_domain_gaps(root)
    end

    def core_gaps(root)
      gaps = []
      gaps << :scaffold unless scaffold_ready?(root)
      gaps << :ruby unless ruby_ready?(root)
      gaps
    end
    private_class_method :core_gaps

    def file_domain_gaps(root)
      FILE_DOMAINS.reject { |domain| domain_ready?(root, domain) }
    end
    private_class_method :file_domain_gaps

    def scaffold_ready?(root)
      File.file?(File.join(root, "Dockerfile.dev"))
    end

    def ruby_ready?(root)
      gemfile = File.join(root, Standardize::Contract.gemfile)
      mise = File.join(root, Standardize::Contract.mise)
      return false unless File.file?(gemfile) && File.file?(mise)

      File.read(gemfile).match?(Standardize::RubyPin::Gemfile::EXISTING)
    end

    def domain_ready?(root, domain)
      Standardize::DomainFiles.entries(domain).all? do |entry|
        File.file?(File.join(root, entry.fetch(:path)))
      end
    end
  end
end
