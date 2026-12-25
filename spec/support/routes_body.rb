# frozen_string_literal: true

# The body of a config/routes.rb with the given lines in its draw block, for the specs of the patches that edit it.
module RoutesBody
  module_function

  # @param lines [Array<String>] each a line of the block, without its indentation
  # @return [String]
  def draw(*lines)
    ["Rails.application.routes.draw do\n", *lines.map { |line| "  #{line}\n" }, "end\n"].join
  end
end
