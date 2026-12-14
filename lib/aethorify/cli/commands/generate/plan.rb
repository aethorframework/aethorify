# frozen_string_literal: true

require_relative "endpoint_route"
require_relative "arguments"
require_relative "versioned_name"

module Aethorify
  module CLI
    module Commands
      class Generate
        # Translates `aethorify g COMMAND ...` into the `bin/rails generate` calls that run it.
        #
        # | Command    | Rails generator | Aethor layer                                            |
        # |------------|-----------------|---------------------------------------------------------|
        # | `resource` | `model`         | `aethor:endpoint` with the five CRUD actions            |
        # | `entity`   | `model`         | `aethor:endpoint` with the actions given by `--actions` |
        # | `page`     | `controller`    | `aethor:page`                                           |
        # | `endpoint` | none            | `aethor:endpoint` with the one action of VERB PATH      |
        #
        # Rails' own generator writes the model, never the controller or the route: those belong to an API
        # version (`/v1/orders`, `V1::OrdersController`), which the Aethor layer writes. `page` asks Rails for
        # a controller inside the version (`v1/health`). `--api-version v2` picks another version than `v1`.
        #
        # `-o` or `--operations` (for `resource`, `entity` and `endpoint`) goes to `aethor:endpoint` only: the
        # controller then calls one operation per action. Any other generator is passed to Rails as it is.
        class Plan
          # Raised when the arguments do not describe a command.
          class Error < StandardError
          end

          CRUD = %w[index show create update destroy].freeze
          DEFAULT_VERSION = "v1"
          LAYERS = {
            "endpoint" => "aethor:endpoint",
            "entity" => "aethor:endpoint",
            "page" => "aethor:page",
            "resource" => "aethor:endpoint",
          }.freeze
          RAILS = {
            "resource" => "model",
            "entity" => "model",
            "page" => "controller"
          }.freeze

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
              [RAILS.fetch("resource"), *@arguments.without_operations],
              [layer, *named, "--actions", *CRUD, *@arguments.operations_option, *@arguments.api_version_option],
            ]
          end

          def entity_steps
            [
              [RAILS.fetch("entity"), *@arguments.without_actions],
              [
                layer,
                *named,
                *@arguments.actions_option,
                *@arguments.operations_option,
                *@arguments.api_version_option,
              ],
            ]
          end

          def page_steps
            versioned = page_arguments
            [
              [RAILS.fetch("page"), *versioned, "--no-request-specs"],
              [layer, *versioned.reject { |arg| arg.start_with?("-") }],
            ]
          end

          # The arguments of a page with its name inside the module of the API version (`health` becomes
          # `v1/health`): Rails' controller generator then writes `V1::HealthController` and routes it in
          # `namespace :v1`. A name that starts with a version is left as it is.
          def page_arguments
            VersionedName.new(@arguments.name, page_version).in(@arguments.all)
          end

          def page_version
            @arguments.api_version || DEFAULT_VERSION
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
                *@arguments.api_version_option,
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
