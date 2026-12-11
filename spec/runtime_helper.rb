# frozen_string_literal: true

# A small Rails app with the gem, for the specs of the runtime classes: an API-only app on an
# in-memory SQLite database, with the classes an app that runs `aethorify init` defines.
require "spec_helper"

require "rails"
require "active_record/railtie"
require "action_controller/railtie"
require "aethorify/railtie"

# The app of the runtime specs.
module RuntimeApp
  # Rails application of the runtime specs.
  class Application < Rails::Application
    config.load_defaults 8.1
    config.api_only = true
    config.eager_load = false
    config.root = File.expand_path("runtime_app", __dir__)
    config.secret_key_base = "runtime-specs"
    config.logger = Logger.new(nil)
    config.active_support.report_deprecations = false
  end
end

ENV["DATABASE_URL"] = "sqlite3::memory:"
Rails.env = "test"
RuntimeApp::Application.initialize! unless RuntimeApp::Application.initialized?

require "rspec/rails"

ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table :probes, force: true do |table|
    table.string :name
  end
end

# Base of the models of the runtime specs, as in an app.
class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class
end

# A model the operation specs write, to check that a Failure rolls the writes back.
class Probe < ApplicationRecord
end

# What `aethorify init` writes in an app.
class ApplicationController < ActionController::API
  include Aethorify::JsonApi
end

# Base of the contracts of the runtime specs, as in an app.
class ApplicationContract < Dry::Validation::Contract
end

# Base of the operations of the runtime specs, as in an app.
class ApplicationOperation < Aethorify::Operation
end

# Base of the organizers of the runtime specs, as in an app.
class ApplicationOrganizer < ApplicationOperation
  include Aethorify::Organizer
end

# Base of the blueprints of the runtime specs, as in an app.
class ApplicationBlueprint < Aethorify::Blueprint
end

RSpec.configure do |config|
  config.use_transactional_fixtures = true
end
