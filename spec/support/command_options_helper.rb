# frozen_string_literal: true

# Builds {Aethorify::CLI::CommandOptions} for request/command specs.
module CommandOptionsHelper
  module_function

  def command_options(mode: :apply, verbosity: :quiet, scope: :gaps)
    Aethorify::CLI::CommandOptions.new(mode:, verbosity:, scope:)
  end
end
