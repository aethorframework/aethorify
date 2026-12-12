# frozen_string_literal: true

require_relative "../apply/applicator"
require_relative "../apply/body_apply"
require_relative "contract"
require_relative "../gemfile/additions"
require_relative "hooks_reek_exclude_patch"
require_relative "image_processing_patch"
require_relative "module_comment_patch"
require_relative "../apply/path_outcome"
require_relative "../apply/report"

module Aethorify
  module Standardize
    # File + Gemfile mutations for the `hooks` domain of `aethorify init`.
    class HooksApply
      REEK = ".reek.yml"
      # Rails generates these classes without a comment, which Reek reports (IrresponsibleModule).
      DESCRIBED = {
        "app/controllers/application_controller.rb" =>
          ModuleCommentPatch.new("ApplicationController", "Base of every controller of the API."),
        "app/jobs/application_job.rb" =>
          ModuleCommentPatch.new("ApplicationJob", "Base of every background job."),
        "app/models/application_record.rb" =>
          ModuleCommentPatch.new("ApplicationRecord", "Base of every Active Record model."),
        "config/application.rb" =>
          ModuleCommentPatch.new("Application", "The Rails application: its configuration starts here."),
      }.freeze

      def initialize(context)
        @context = context
      end

      # @return [Boolean]
      def gemfile?
        File.file?(gemfile_path)
      end

      # @return [Apply::Report]
      def report
        files = Apply::Applicator.apply(@context, Contract.operations_for(:hooks))
        Apply::Report.new(outcomes: files.outcomes + [gemfile_outcome, reek_outcome, *described_outcomes])
      end

      # @return [void]
      def chmod_helpers
        @context.persist { Contract.executables.each { |relative| chmod_one(relative) } }
      end

      private

      def gemfile_path
        File.join(@context.root, Contract.gemfile)
      end

      def gemfile_outcome
        rewritten = Gemfile::Additions.apply(
          ImageProcessingPatch.apply(File.read(gemfile_path)),
          Contract.gems_for(:hooks),
        )
        Apply::BodyApply.call(@context, Contract.gemfile, rewritten)
      end

      def reek_outcome
        patch_outcome(REEK, HooksReekExcludePatch)
      end

      def described_outcomes
        DESCRIBED.map { |relative, patch| patch_outcome(relative, patch) }
      end

      def patch_outcome(relative, patch)
        full = File.join(@context.root, relative)
        return Apply::PathOutcome.skipped(relative) unless File.file?(full)

        Apply::BodyApply.call(@context, relative, patch.apply(File.read(full)))
      end

      def chmod_one(relative)
        path = File.join(@context.root, relative)
        File.chmod(0o755, path) if File.file?(path)
      end
    end
  end
end
