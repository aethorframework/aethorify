# frozen_string_literal: true

require "aethor_kit/thor"
require_relative "kit"

module Aethorify
  module CLI
    # The Thor shell of the kit ({AethorKit::Cli::Shell}, which shows Thor's color names in the palette of the
    # brand) writing to the stream a command was given, so the report writer of the kit can print to it. It
    # shows color only when that stream is a terminal and NO_COLOR is not set.
    class ConsoleShell < AethorKit::Cli::Shell
      # @param io [IO]
      def initialize(io)
        super()
        @io = io
      end

      # @return [IO] the stream the command was given
      def stdout = @io
    end
  end
end
