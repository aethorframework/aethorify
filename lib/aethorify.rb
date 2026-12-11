# frozen_string_literal: true

require_relative "aethorify/version"

# Rails wrapper for API microservices. In a Rails app (`gem "aethorify"` in its Gemfile) it gives the
# base classes the app's own classes inherit from, as Rails does with ApplicationRecord, and its
# generators. The `aethorify` command lives in `aethorify/command_line`.
module Aethorify
  # Base error for the aethorify gem.
  class Error < StandardError; end

  autoload :Blueprint, "aethorify/blueprint"
  autoload :JsonApi, "aethorify/json_api"
  autoload :Operation, "aethorify/operation"
  autoload :OperationContext, "aethorify/operation_context"
  autoload :Organizer, "aethorify/organizer"
end

require_relative "aethorify/railtie" if defined?(Rails::Railtie)
