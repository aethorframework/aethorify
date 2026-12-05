# frozen_string_literal: true

require_relative "applicator"
require_relative "body_apply"
require_relative "contract"
require_relative "path_outcome"
require_relative "report"
require_relative "scaffold_gems"

module Aethorify
  module Standardize
    # Container contract + RSpec harness files for the `scaffold` domain of `aethorify init`.
    class ScaffoldApply
      ROUTES = "config/routes.rb"

      def initialize(context)
        @context = context
      end

      # @return [Symbol, nil]
      def ready_error
        return :missing_gemfile unless File.file?(gemfile_path)
        return :missing_routes unless File.file?(routes_path)

        nil
      end

      # @return [Report]
      def report
        files = Applicator.apply(@context, Contract.operations_for(:scaffold))
        combined = Report.new(outcomes: files.outcomes + [gemfile_outcome])
        chmod_helpers
        combined
      end

      private

      def gemfile_path
        File.join(@context.root, Contract.gemfile)
      end

      def routes_path
        File.join(@context.root, ROUTES)
      end

      def gemfile_outcome
        BodyApply.call(@context, Contract.gemfile, ScaffoldGems.apply(File.read(gemfile_path)))
      end

      def chmod_helpers
        @context.persist { Contract.executables(:scaffold).each { |relative| chmod_one(relative) } }
      end

      def chmod_one(relative)
        path = File.join(@context.root, relative)
        File.chmod(0o755, path) if File.file?(path)
      end
    end
  end
end
