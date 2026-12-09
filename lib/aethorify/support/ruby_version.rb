# frozen_string_literal: true

module Aethorify
  module Support
    # Reads the Ruby version pinned in `.ruby-version`.
    module RubyVersion
      PATH = File.expand_path("../../../.ruby-version", __dir__)

      class << self
        # @return [String]
        def read
          File.read(PATH).strip
        end
      end
    end
  end
end
