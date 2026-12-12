# frozen_string_literal: true

require_relative "update_gems"

module Aethorify
  module CLI
    module Commands
      # Rewrites Gemfile ~> pins to newest available (via `bundle outdated`), then
      # runs bundle update (`aethorify gems upgrade`) — including major bumps.
      class UpgradeGems < UpdateGems
        protected

        def gems_mode
          :upgrade
        end

        def completion_message
          dry_run? ? "Would upgrade gems" : "Gems upgraded"
        end
      end
    end
  end
end
