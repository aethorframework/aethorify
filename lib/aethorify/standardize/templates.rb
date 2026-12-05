# frozen_string_literal: true

module Aethorify
  module Standardize
    # On-disk root for managed file templates shipped with aethorify.
    module Templates
      ROOT = File.expand_path("../templates", __dir__).freeze
    end
  end
end
