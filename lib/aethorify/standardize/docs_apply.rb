# frozen_string_literal: true

require_relative "applicator"
require_relative "application_controller_patch"
require_relative "autoload_lib_patch"
require_relative "body_apply"
require_relative "contract"
require_relative "docs_gems"
require_relative "docs_reek_patch"
require_relative "docs_rubocop_patch"
require_relative "docs_test_hosts_patch"
require_relative "legacy_copies"
require_relative "path_outcome"
require_relative "report"
require_relative "routes_patch"

module Aethorify
  module Standardize
    # File + Gemfile + routes mutations for the `docs` domain of `aethorify init`.
    class DocsApply
      APPLICATION_CONTROLLER = "app/controllers/application_controller.rb"
      JSON_API_CONCERN = "app/controllers/concerns/json_api.rb"
      # Files that are patched when the app has them.
      PATCHES = {
        "config/application.rb" => AutoloadLibPatch,
        ".reek.yml" => DocsReekPatch,
        ".rubocop.yml" => DocsRubocopPatch,
        "config/environments/test.rb" => DocsTestHostsPatch,
      }.freeze
      ROUTES = "config/routes.rb"

      def initialize(context)
        @context = context
        @root_occupied = false
      end

      attr_reader :root_occupied

      # @return [Symbol, nil]
      def ready_error
        return :missing_gemfile unless File.file?(gemfile_path)
        return :missing_routes unless File.file?(routes_path)

        nil
      end

      # @return [Report]
      def report
        @root_occupied = RoutesPatch.root_occupied?(File.read(routes_path))
        legacy = LegacyCopies.remove(@context, :docs)
        files = Applicator.apply(@context, Contract.operations_for(:docs))
        Report.new(outcomes: legacy + files.outcomes + surgical_outcomes)
      end

      private

      def surgical_outcomes
        [
          gemfile_outcome,
          routes_outcome,
          application_controller_outcome,
          *PATCHES.map { |relative, patcher| optional_patch(relative, patcher) },
        ]
      end

      def gemfile_path
        File.join(@context.root, Contract.gemfile)
      end

      def routes_path
        File.join(@context.root, ROUTES)
      end

      def gemfile_outcome
        BodyApply.call(@context, Contract.gemfile, DocsGems.apply(File.read(gemfile_path)))
      end

      def routes_outcome
        BodyApply.call(@context, ROUTES, RoutesPatch.apply(File.read(routes_path)))
      end

      # In a dry run the legacy concern is still on disk, so the include it would get is not shown.
      def application_controller_outcome
        full = File.join(@context.root, APPLICATION_CONTROLLER)
        return PathOutcome.skipped(APPLICATION_CONTROLLER) unless File.file?(full)

        BodyApply.call(
          @context,
          APPLICATION_CONTROLLER,
          ApplicationControllerPatch.public_send(json_api_patch, File.read(full)),
        )
      end

      # @return [Symbol] the ApplicationControllerPatch method for this app
      def json_api_patch
        File.file?(File.join(@context.root, JSON_API_CONCERN)) ? :keep_own_concern : :apply
      end

      def optional_patch(relative, patcher)
        full = File.join(@context.root, relative)
        return PathOutcome.skipped(relative) unless File.file?(full)

        BodyApply.call(@context, relative, patcher.apply(File.read(full)))
      end
    end
  end
end
