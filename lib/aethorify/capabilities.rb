# frozen_string_literal: true

require_relative "capabilities/selection"
require_relative "capabilities/switch"
require_relative "capabilities/container/docker/adapter"
require_relative "capabilities/ruby/mise/adapter"
require_relative "capabilities/quality/rspec_rubocop/adapter"
require_relative "capabilities/guides/agents/adapter"
require_relative "capabilities/operations/dry_operation/adapter"
require_relative "capabilities/api/json_api/adapter"
require_relative "capabilities/api_docs/rswag_scalar/adapter"
require_relative "capabilities/api_docs/rswag_rapidoc/adapter"
require_relative "capabilities/service/aethor_yml/adapter"
require_relative "capabilities/automation/lefthook_github_actions/adapter"

module Aethorify
  # What `aethorify init` sets up in an app, one capability at a time (quality, api_docs...), each
  # with the adapter (the tool) that provides it. Each adapter lives in
  # capabilities/<capability>/<adapter>/: adapter.yml lists its files and gems, templates/ holds what it
  # writes and adapter.rb what it needs code for (patches, readiness, warnings). An app chooses another
  # adapter than the default in `.aethorify.yml` (Selection).
  module Capabilities
    # Every adapter, grouped by capability in the order `init` applies them: ruby pins the
    # Dockerfile.dev container writes, quality comments the classes api then patches, and automation
    # reads the workflows the app already has. `service` follows api_docs, because it lists the documents
    # api_docs writes. A capability's default is the adapter whose adapter.yml
    # says `default: true`, or its only adapter.
    ADAPTERS = [
      Container::Docker::Adapter,
      Ruby::Mise::Adapter,
      Quality::RspecRubocop::Adapter,
      Guides::Agents::Adapter,
      Operations::DryOperation::Adapter,
      Api::JsonApi::Adapter,
      ApiDocs::RswagScalar::Adapter,
      ApiDocs::RswagRapidoc::Adapter,
      Service::AethorYml::Adapter,
      Automation::LefthookGithubActions::Adapter,
    ].freeze

    # The default adapter of each capability, in `init` order.
    DEFAULTS = Selection.new(ADAPTERS, nil).classes.freeze

    module_function

    # @param context [Apply::Context] the app
    # @return [Array<Adapter>] the adapter of each capability for that app (Selection)
    # @raise [Error] when `.aethorify.yml` names an adapter that does not exist
    def active(context)
      Selection.new(ADAPTERS, context.root).classes.map { |adapter| adapter.new(context) }
    end

    # @param root [String, nil] the app; without one, the defaults
    # @return [Array<String>] the label of the adapter of each capability, e.g. `api_docs/rswag_scalar`
    # @raise [Error] when `.aethorify.yml` names an adapter that does not exist
    def labels(root = nil)
      Selection.new(ADAPTERS, root).classes.map { |adapter| adapter::MANIFEST.label }
    end

    # @param manifest [Manifest] an adapter's
    # @return [Array<Apply::FileHistory::Entry>] the copies the adapter removes before it writes: the
    #   files an earlier aethorify wrote that moved into the gem, and the files of the other adapters of
    #   its capability that it does not write itself, so switching adapters leaves no stale file behind
    def leftovers(manifest)
      retired_copies(manifest) + sibling_copies(manifest)
    end

    # @param manifest [Manifest]
    # @return [Array<Apply::FileHistory::Entry>] the files an earlier aethorify wrote that moved into the gem
    def retired_copies(manifest)
      own = manifest.files.map(&:path)
      Apply::FileHistory.retired(manifest.capability).reject { |entry| own.include?(entry.path) }
    end

    # @param manifest [Manifest]
    # @return [Array<Apply::FileHistory::Entry>] the files of the other adapters of its capability that it
    #   does not write itself
    def sibling_copies(manifest)
      own = manifest.files.map(&:path)
      siblings(manifest).flat_map { |sibling| sibling::MANIFEST.leftover_entries(own) }
    end

    # @param manifest [Manifest]
    # @return [Array<Class>] the other adapters of its capability
    def siblings(manifest)
      ADAPTERS.select do |adapter|
        other = adapter::MANIFEST
        other.capability == manifest.capability && other != manifest
      end
    end

    # @param capability [String]
    # @param root [String, nil] the app
    # @return [Array<String>] the gems the app's adapters of the other capabilities add
    def gems_besides(capability, root)
      Selection.new(ADAPTERS, root).classes
        .reject { |adapter| adapter::MANIFEST.capability == capability }
        .flat_map { |adapter| adapter::MANIFEST.gem_names }
    end

    # @param root [String, nil] the app; without one, the defaults
    # @return [Array<Symbol>] what `aethor:endpoint` writes: the parts the app's adapters list
    #   (Adapter::ENDPOINT_PARTS), in their order
    # @raise [Error] when `.aethorify.yml` names an adapter that does not exist
    def endpoint_parts(root = nil)
      Selection.new(ADAPTERS, root).classes.flat_map { |adapter| adapter::ENDPOINT_PARTS }.uniq
    end

    # @return [Hash{String => String, nil}] every gem the adapters add, with its constraint
    def gem_constraints
      Gemfile::Catalog.constraints(ADAPTERS.map { |adapter| adapter::MANIFEST.gems })
    end
  end
end
