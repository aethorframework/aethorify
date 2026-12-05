# frozen_string_literal: true

require_relative "aethorify/version"
require_relative "aethorify/cli"
require_relative "aethorify/generate"
require_relative "aethorify/init"
require_relative "aethorify/new_app"
require_relative "aethorify/update_gems"
require_relative "aethorify/upgrade_gems"
require_relative "aethorify/update_actions"
require_relative "aethorify/upgrade_actions"

module Aethorify
  # Base error for the aethorify gem.
  class Error < StandardError; end
end
