# frozen_string_literal: true

# Builds {Aethorify::CLI::CommandOptions} for request/command specs.
module CommandOptionsHelper
  DEFAULTS = {
    mode: :apply,
    verbosity: :quiet,
    scope: :gaps,
    output: :text,
  }.freeze

  module_function

  def command_options(**overrides)
    Aethorify::CLI::CommandOptions.new(**DEFAULTS, **overrides)
  end
end
