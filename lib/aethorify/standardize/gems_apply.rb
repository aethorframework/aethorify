# frozen_string_literal: true

require_relative "../support/process_runner"
require_relative "../apply/body_apply"
require_relative "contract"
require_relative "../gemfile/rewriter"
require_relative "../gemfile/outdated_versions"
require_relative "../apply/report"

module Aethorify
  module Standardize
    # Runs bundle update for `aethorify gems update` / `gems upgrade`.
    class GemsApply
      # Bundle apply outcome: standardize report plus optional capture error.
      Result = Data.define(:report, :bundle_success, :bundle_error) do
        def raise_bundle_failure(error_class)
          return if bundle_success
          return unless bundle_error

          raise error_class, bundle_error.to_s.strip
        end
      end

      def initialize(context, mode: :conservative, output: :silent)
        @context = context
        @mode = mode
        @output = output
      end

      # @return [Symbol, nil]
      def ready_error
        return :missing_gemfile unless File.file?(gemfile_path)
        return :missing_lockfile unless File.file?(lockfile_path)

        nil
      end

      # @return [Result]
      def apply
        outcomes = []
        outcomes << rewrite_gemfile if upgrade?
        if dry_run?
          return Result.new(report: Apply::Report.new(outcomes: outcomes), bundle_success: true, bundle_error: nil)
        end

        bundle_success, bundle_error = run_bundle_update
        Result.new(
          report: Apply::Report.new(outcomes: outcomes),
          bundle_success: bundle_success,
          bundle_error: bundle_error
        )
      end

      private

      def upgrade?
        @mode == :upgrade
      end

      def dry_run?
        @context.dry_run?
      end

      def root
        @context.root
      end

      def gemfile_path
        File.join(root, Contract.gemfile)
      end

      def lockfile_path
        File.join(root, "Gemfile.lock")
      end

      def rewrite_gemfile
        rewritten = Gemfile::Rewriter.apply(
          File.read(gemfile_path),
          File.read(lockfile_path),
          overrides: outdated_versions
        )
        Apply::BodyApply.call(@context, Contract.gemfile, rewritten)
      end

      # Newest versions beyond Gemfile constraints (majors included). Exit 1 is normal.
      def outdated_versions
        result = Support::ProcessRunner.capture(
          "bundle",
          "outdated",
          "--parseable",
          "--only-explicit",
          chdir: root
        )
        Gemfile::OutdatedVersions.parse(result.stdout)
      end

      def run_bundle_update
        return [Support::ProcessRunner.stream("bundle", "update", chdir: root), nil] if stream_output?

        case Support::ProcessRunner.capture("bundle", "update", chdir: root)
        in { success: true }
          [true, nil]
        in { success: false, stderr: err }
          [false, err]
        end
      end

      def stream_output?
        @output == :stream
      end
    end
  end
end
