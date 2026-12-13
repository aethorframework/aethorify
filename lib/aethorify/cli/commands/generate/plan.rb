# frozen_string_literal: true

require_relative "endpoint_route"
require_relative "arguments"

module Aethorify
  module CLI
    module Commands
      class Generate
        # Translates `aethorify g COMMAND ...` into the `bin/rails generate` calls that run it.
        #
        # | Command    | Rails generator | Aethor layer                                            |
        # |------------|-----------------|---------------------------------------------------------|
        # | `resource` | `scaffold`      | `aethor:endpoint` with the five CRUD actions            |
        # | `entity`   | `resource`      | `aethor:endpoint` with the actions given by `--actions` |
        # | `page`     | `controller`    | `aethor:page`                                           |
        # | `endpoint` | none            | `aethor:endpoint` with the one action of VERB PATH      |
        #
        # `-o` or `--operations` (for `resource`, `entity` and `endpoint`) goes to `aethor:endpoint` only: the
        # controller then calls one operation per action. Any other generator is passed to Rails as it is.
        class Plan
          # Raised when the arguments do not describe a command.
          class Error < StandardError
          end

          CRUD = %w[index show create update destroy].freeze
          LAYERS = {
            "endpoint" => "aethor:endpoint",
            "entity" => "aethor:endpoint",
            "page" => "aethor:page",
            "resource" => "aethor:endpoint",
          }.freeze
          RAILS = { "resource" => "scaffold", "entity" => "resource", "page" => "controller" }.freeze

          # @param args [Array<String>] the command and its arguments
          def initialize(args)
            @command, *rest = args
            @arguments = CLI::Commands::Generate::Arguments.new(rest)
          end

          # @return [String, nil] the Aethor generator the command needs, e.g. `aethor:endpoint`
          def layer
            LAYERS[@command]
          end

          # @return [Array<Array<String>>] the arguments of each `bin/rails generate` call, in order
          def steps
            return [[@command, *@arguments.all]] unless layer
            return [[RAILS.fetch(@command, layer), "--help"]] if @arguments.help?

            command_steps
          rescue CLI::Commands::Generate::EndpointRoute::Error => error
            raise Error, error.message
          end

          private

          def command_steps
            case @command
            when "resource" then resource_steps
            when "entity" then entity_steps
            when "page" then page_steps
            else endpoint_steps
            end
          end

          def resource_steps
            [
              [RAILS.fetch("resource"), *@arguments.without_operations, *@arguments.spec_flags],
              [layer, *named, "--actions", *CRUD, "--replace-controller", *@arguments.operations_option],
            ]
          end

          def entity_steps
            actions = @arguments.actions_option
            replace = actions.empty? ? [] : ["--replace-controller"]
            [
              [RAILS.fetch("entity"), *@arguments.without_actions, *@arguments.spec_flags],
              [layer, *named, *actions, *replace, *@arguments.operations_option],
            ]
          end

          def page_steps
            [
              [RAILS.fetch("page"), *@arguments.all, "--no-request-specs"],
              [layer, @arguments.name, *@arguments.words],
            ]
          end

          def endpoint_steps
            verb, path = @arguments.words.unshift(@arguments.name).compact
            route = CLI::Commands::Generate::EndpointRoute.new(verb, path)
            [
              [
                layer,
                route.resource,
                *@arguments.attributes,
                "--collection",
                "--actions",
                route.action,
                *@arguments.operations_option,
              ]
            ]
          end

          def named
            [@arguments.name, *@arguments.attributes]
          end
        end
      end
    end
  end
end
