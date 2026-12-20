# frozen_string_literal: true

require_relative "kit"

module Aethorify
  module CLI
    # A one-line activity indicator under the current output line, so a long quiet step does not
    # look stuck: the bolt of the brand, in amber on a color terminal, with the seconds elapsed. It draws
    # only on a terminal and erases itself when the step ends. Call {#tick} regularly while the step runs
    # and {#finish} when it ends.
    class Spinner
      INDENT = "       "
      CLEAR = "\r\e[K"

      # @param io [IO]
      def initialize(io)
        @io = io
        @steps = 0
        @started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        @drawn = false
      end

      # Draws the next frame with the seconds elapsed.
      #
      # @return [void]
      def tick
        return unless @io.tty?

        elapsed = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - @started).to_i
        @io.print("#{CLEAR}#{INDENT}#{AethorKit::Spinner::Bolt.glyph(@steps, @io)} #{elapsed}s")
        @steps += 1
        @drawn = true
      end

      # Erases the indicator.
      #
      # @return [void]
      def finish
        @io.print(CLEAR) if @drawn
        @drawn = false
      end
    end
  end
end
