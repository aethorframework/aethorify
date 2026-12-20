# frozen_string_literal: true

require "aethor_kit"
require_relative "../version"

module Aethorify
  module CLI
    # Gives the shared terminal kit ({AethorKit}: palette, logo, spinners) what is aethorify's: its version
    # and the wordmark that stands beside the logo.
    module Kit
      WORDS = { "logo.wordmark" => "A E T H O R I F Y" }.freeze

      class << self
        # @return [void]
        def configure!
          AethorKit.configure do |settings|
            settings.program_version = VERSION
            settings.translator = method(:translate)
          end
        end

        # @param key [String] a key of {AethorKit::Text}
        # @return [String, nil] aethorify's own word for it, nil to keep the kit's default
        def translate(key, **)
          WORDS[key]
        end
      end
    end
  end
end

Aethorify::CLI::Kit.configure!
