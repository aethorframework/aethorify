# frozen_string_literal: true

require "yaml"

require_relative "template_body"

module Aethorify
  module Standardize
    # The earlier versions of the templates `init` writes only once (`force: skip_existing`), from
    # template_history.yml (written by script/template_history.rb). A file an app never changed is one
    # of them, rendered with the app's vars, and `init` replaces it with the current template; a file
    # the app changed stays.
    module TemplateHistory
      FILE = File.expand_path("template_history.yml", __dir__)
      VERSIONS = YAML.safe_load_file(FILE).freeze

      module_function

      # @param source [String] template key, e.g. `docs/swagger_helper.rb.erb`
      # @param body [String, nil] the app's file
      # @param vars [Hash] the app's template vars
      # @return [Boolean] whether the file is an earlier version of the template, as init wrote it
      def earlier?(source, body, vars:)
        return false unless body

        render = renderer(source, vars)
        VERSIONS.fetch(source, []).any? { |template| rendered(render, template) == body }
      end

      # @return [Proc] how a version of +source+ becomes a file: rendered with +vars+ when it is ERB
      def renderer(source, vars)
        return :itself.to_proc unless source.end_with?(".erb")

        ->(template) { TemplateBody.render_erb(template, vars) }
      end
      private_class_method :renderer

      # An earlier template may read a var the current ones no longer pass: it does not match.
      def rendered(render, template)
        render.call(template)
      rescue NameError
        nil
      end
      private_class_method :rendered
    end
  end
end
