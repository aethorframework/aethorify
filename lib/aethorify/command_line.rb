# frozen_string_literal: true

# The `aethorify` command: what `exe/aethorify` loads. A Rails app that has the gem in its Gemfile
# loads only `aethorify` (the runtime classes and the Railtie), not this.
require_relative "../aethorify"
require_relative "cli"
