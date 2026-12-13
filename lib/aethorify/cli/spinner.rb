# frozen_string_literal: true

module Aethorify
  module CLI
    # A one-line activity indicator under the current output line, so a long quiet step does not
    # look stuck. It draws only on a terminal and erases itself when the step ends. Call {#tick}
    # regularly while the step runs and {#finish} when it ends.
    class Spinner
      FRAMES = %w[⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏].freeze
      INDENT = "       "
      CLEAR = "\r\e[K"

      # @param io [IO]
      def initialize(io)
        @io = io
        @frames = FRAMES.cycle
        @started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        @drawn = false
      end

      # Draws the next frame with the seconds elapsed.
      #
      # @return [void]
      def tick
        return unless @io.tty?

        elapsed = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - @started).to_i
        @io.print("#{CLEAR}#{INDENT}#{@frames.next} #{elapsed}s")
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
