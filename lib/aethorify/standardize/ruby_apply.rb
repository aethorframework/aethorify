# frozen_string_literal: true

require_relative "applicator"
require_relative "body_apply"
require_relative "contract"
require_relative "operation"
require_relative "report"
require_relative "ruby_pin"

module Aethorify
  module Standardize
    # Mise + Gemfile `ruby file:` + Dockerfile pin rewrites. Never overwrites `.ruby-version`.
    class RubyApply
      def initialize(context)
        @context = context
      end

      # @return [Symbol, nil]
      def ready_error
        return :missing_gemfile unless File.file?(join(Contract.gemfile))

        nil
      end

      # @return [Report]
      def report
        Report.new(outcomes: [mise_outcome, gemfile_outcome] + dockerfile_outcomes)
      end

      # @return [Array<String>]
      def hardcoded_hits
        RubyPin::Scanner.hits(@context.root)
      end

      private

      def join(relative)
        File.join(@context.root, relative)
      end

      def dockerfiles
        Contract.dockerfiles.select { |name| File.file?(join(name)) }
      end

      def mise_outcome
        relative = Contract.mise
        return write_mise_template unless File.file?(join(relative))

        rewrite_file(relative, RubyPin::Mise)
      end

      def write_mise_template
        Applicator.apply(
          @context,
          [Operation.new(relative_path: Contract.mise, kind: :file, source: Contract.mise_source)]
        ).outcomes.first
      end

      def gemfile_outcome
        rewrite_file(Contract.gemfile, RubyPin::Gemfile)
      end

      def dockerfile_outcomes
        dockerfiles.map { |name| rewrite_file(name, RubyPin::Dockerfile) }
      end

      def rewrite_file(relative, editor)
        BodyApply.call(@context, relative, editor.apply(File.read(join(relative))))
      end
    end
  end
end
