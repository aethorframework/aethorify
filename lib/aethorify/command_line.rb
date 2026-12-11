# frozen_string_literal: true

# The `aethorify` command: what `exe/aethorify` loads. A Rails app that has the gem in its Gemfile
# loads only `aethorify` (the runtime classes and the Railtie), not this.
require_relative "../aethorify"
require_relative "cli"
require_relative "generate"
require_relative "init"
require_relative "new_app"
require_relative "update_gems"
require_relative "upgrade_gems"
require_relative "update_actions"
require_relative "upgrade_actions"
