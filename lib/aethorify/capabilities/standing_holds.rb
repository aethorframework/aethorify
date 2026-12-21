# frozen_string_literal: true

module Aethorify
  module Capabilities
    # What an adapter says on every run about the files it leaves alone because the app changed them:
    # the groups of files that only work together (FileGroup), and the files that lack what its other files
    # use (Gap), whether the adapter applies or is already present.
    module StandingHolds
      # @return [Array<String>] what `init` tells the operator on every run, also when the adapter is present
      #   and left alone, so a problem that does not make it missing is not silent: by default, each group
      #   of files it leaves alone and each file that lacks what the others use. An adapter that adds its
      #   own calls super.
      def standing_warnings
        (standing_holds + standing_gaps).map(&:message)
      end

      # @return [Array<Hold>] the groups, for the tools that read what `init` reports
      #   (`init --dry-run --json`)
      def standing_holds
        manifest.holds(AppFiles.new(file_context))
      end

      # @return [Array<Gap>] the files, for the same tools
      def standing_gaps
        manifest.gaps(AppFiles.new(file_context))
      end

      # Hands the groups and the files to the reporter that lists them apart from the warnings.
      #
      # @param reporter [CLI::Reporter, CLI::JsonReporter]
      def report_standing(reporter)
        reporter.holds(label, standing_holds)
        reporter.gaps(label, standing_gaps)
      end
    end
  end
end
