# frozen_string_literal: true

require_relative "../../adapter"
require_relative "image_processing_patch"
require_relative "module_comment_patch"
require_relative "reek_exclude_patch"

module Aethorify
  module Capabilities
    module Quality
      module RspecRubocop
        # The quality capability with RSpec, RuboCop, Reek, SimpleCov, Brakeman and bundler-audit:
        # their configuration, the spec helpers and the gems.
        class Adapter < Capabilities::Adapter
          # Rails generates these classes without a comment, which Reek reports (IrresponsibleModule).
          DESCRIBED = {
            "app/controllers/application_controller.rb" => ModuleCommentPatch.new(
              "ApplicationController",
              "Base of every controller of the API."
            ),
            "app/jobs/application_job.rb" => ModuleCommentPatch.new(
              "ApplicationJob",
              "Base of every background job."
            ),
            "app/models/application_record.rb" => ModuleCommentPatch.new(
              "ApplicationRecord",
              "Base of every Active Record model."
            ),
            "config/application.rb" => ModuleCommentPatch.new(
              "Application",
              "The Rails application: its configuration starts here."
            ),
          }.freeze
          MANIFEST = Manifest.load(__dir__)
          PATCHES = { ".reek.yml" => ReekExcludePatch }.merge(DESCRIBED).freeze
          # The comments Reek asks of the model and the controller `aethor:endpoint` works on.
          ENDPOINT_PARTS = %i[class_comments].freeze

          # @return [Hash{String => #apply}]
          def patches
            PATCHES
          end

          private

          # Rails declares image_processing at a major the other gems do not resolve with.
          def gemfile_patch
            ImageProcessingPatch
          end
        end
      end
    end
  end
end
