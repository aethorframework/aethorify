# frozen_string_literal: true

require_relative "update_actions"

module Aethorify
  module CLI
    module Commands
      # Moves GitHub Actions pins to the newest stable version, majors included
      # (`aethorify actions upgrade`): floating `@vN` to the newest major, dotted
      # `@vN.M.P` to the newest release.
      class UpgradeActions < UpdateActions
        # Raised when workflows are missing or apply cannot proceed.
        Error = CLI::Commands::UpdateActions::Error

        protected

        def actions_scope
          :upgrade
        end

        def completion_message
          dry_run? ? "Would upgrade actions" : "Actions upgraded"
        end
      end
    end
  end
end
