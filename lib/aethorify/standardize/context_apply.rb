# frozen_string_literal: true

require_relative "../apply/applicator"
require_relative "../apply/body_apply"
require_relative "contract"
require_relative "../gemfile/additions"
require_relative "../apply/legacy_copies"
require_relative "../apply/path_outcome"
require_relative "../apply/report"
require_relative "../apply/template_body"

module Aethorify
  module Standardize
    # Managed agent-bootstrap files, the README, the operation base classes and the aethorify gem for the
    # `context` domain of `aethorify init`.
    class ContextApply
      README = "README.md"
      README_SOURCE = "context/README.md.erb"
      # How the README of `rails new` starts.
      RAILS_README = "# README\n\nThis README would normally document"

      def initialize(context)
        @context = context
      end

      # @return [Symbol, nil]
      def ready_error
        return :missing_gemfile unless File.file?(gemfile_path)

        nil
      end

      # @return [Apply::Report]
      def report
        legacy = Apply::LegacyCopies.remove(@context, :context)
        files = Apply::Applicator.apply(@context, Contract.operations_for(:context))
        Apply::Report.new(outcomes: legacy + files.outcomes + [gemfile_outcome, readme_outcome])
      end

      private

      # The README Rails writes is a stub; replace it (or write one when there is none). A README the
      # operator wrote is never touched.
      def readme_outcome
        path = File.join(@context.root, README)
        return Apply::PathOutcome.skipped(README) if File.file?(path) && !File.read(path).start_with?(RAILS_README)

        body = Apply::TemplateBody.read(README_SOURCE, vars: @context.vars, templates_root: @context.templates_root)
        Apply::BodyApply.call(@context, README, body)
      end

      def gemfile_path
        File.join(@context.root, Contract.gemfile)
      end

      def gemfile_outcome
        Apply::BodyApply.call(
          @context,
          Contract.gemfile,
          Gemfile::Additions.apply(File.read(gemfile_path), Contract.gems_for(:context)),
        )
      end
    end
  end
end
