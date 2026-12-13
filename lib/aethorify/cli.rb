# frozen_string_literal: true

require_relative "cli/app"

module Aethorify
  # The `aethorify` command: Thor commands in CLI::App, the commands themselves in CLI::Commands, and
  # the helpers they share (reporter, prompts, tool runs) next to them.
  module CLI
    class << self
      # @param argv [Array<String>]
      # @return [Integer] the exit status
      def run(argv)
        App.run(argv)
      end
    end
  end
end
