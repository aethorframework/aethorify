# frozen_string_literal: true

module Aethorify
  module Capabilities
    # What an adapter says on every run about the groups of files that only work together it leaves alone
    # because the app changed some of them (FileGroup), whether the adapter applies or is already present.
    module StandingHolds
      # @return [Array<String>] what `init` tells the operator on every run, also when the adapter is present
      #   and left alone, so a problem that does not make it missing is not silent: by default, each group
      #   of files it leaves alone. An adapter that adds its own calls super.
      def standing_warnings
        standing_holds.map(&:message)
      end

      # @return [Array<Hold>] the same groups, for the tools that read what `init` reports
      #   (`init --dry-run --json`)
      def standing_holds
        manifest.holds(AppFiles.new(file_context))
      end
    end
  end
end
