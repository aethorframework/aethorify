# frozen_string_literal: true

module Aethorify
  module CLI
    # Yes/no question on the terminal. With `answers: :yes` it answers yes without asking, and it
    # answers no when the input is not interactive.
    class Prompt
      YES = ["", "y", "yes"].freeze

      # @param answers [Symbol] +:ask+ to ask the user, +:yes+ to answer yes
      def initialize(input: $stdin, output: $stdout, answers: :ask)
        @input = input
        @output = output
        @answers = answers
      end

      # @param question [String]
      # @return [Boolean]
      def confirm?(question)
        return true if @answers == :yes
        return false unless @input.tty?

        @output.print("#{question} [Y/n] ")
        YES.include?(@input.gets.to_s.strip.downcase)
      end
    end
  end
end
