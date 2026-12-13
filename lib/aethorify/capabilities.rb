# frozen_string_literal: true

require_relative "capabilities/container/docker/adapter"
require_relative "capabilities/ruby/mise/adapter"
require_relative "capabilities/quality/rspec_rubocop/adapter"
require_relative "capabilities/guides/agents/adapter"
require_relative "capabilities/operations/dry_operation/adapter"
require_relative "capabilities/api/json_api/adapter"
require_relative "capabilities/api_docs/rswag_rapidoc/adapter"
require_relative "capabilities/automation/lefthook_github_actions/adapter"

module Aethorify
  # What `aethorify init` sets up in an app, one capability at a time (quality, api_docs...), each
  # with the adapter (the tool) that provides it. Each adapter lives in
  # capabilities/<capability>/<adapter>/: adapter.yml lists its files and gems, templates/ holds what it
  # writes and adapter.rb what it needs code for (patches, readiness, warnings).
  module Capabilities
    # The adapter of each capability, in the order `init` applies them: ruby pins the Dockerfile.dev
    # container writes, quality comments the classes api then patches, and automation reads the
    # workflows the app already has.
    DEFAULTS = [
      Container::Docker::Adapter,
      Ruby::Mise::Adapter,
      Quality::RspecRubocop::Adapter,
      Guides::Agents::Adapter,
      Operations::DryOperation::Adapter,
      Api::JsonApi::Adapter,
      ApiDocs::RswagRapidoc::Adapter,
      Automation::LefthookGithubActions::Adapter,
    ].freeze

    module_function

    # @param context [Apply::Context] the app
    # @return [Array<Adapter>] the default adapter of each capability, for that app
    def defaults(context)
      DEFAULTS.map { |adapter| adapter.new(context) }
    end

    # @return [Array<String>] the label of each default adapter, e.g. `api_docs/rswag_rapidoc`
    def labels
      DEFAULTS.map { |adapter| adapter::MANIFEST.label }
    end

    # @return [Array<Symbol>] what `aethor:endpoint` writes: the parts the default adapters list
    #   (Adapter::ENDPOINT_PARTS), in their order
    def endpoint_parts
      DEFAULTS.flat_map { |adapter| adapter::ENDPOINT_PARTS }.uniq
    end

    # @return [Hash{String => String, nil}] every gem the adapters add, with its constraint
    def gem_constraints
      Gemfile::Catalog.constraints(DEFAULTS.map { |adapter| adapter::MANIFEST.gems })
    end
  end
end
