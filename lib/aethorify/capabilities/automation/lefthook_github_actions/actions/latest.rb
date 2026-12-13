# frozen_string_literal: true

require_relative "../../../../support/process_runner"

module Aethorify
  module Capabilities
    module Automation
      module LefthookGithubActions
        module Actions
          # Resolves stable release versions for a public GitHub Action repo.
          #
          # Versions are integer arrays (`[4]`, `[4, 2]`, `[4, 2, 2]`), one per `vX[.Y[.Z]]`
          # tag. Pre-release tags such as `v5.0.0-rc1` are ignored.
          class Latest
            TAG_LINE = %r{\trefs/tags/v(\d+(?:\.\d+)*)(?:\^\{\})?$}

            # Resolves versions via `git ls-remote --tags` against GitHub.
            module RemoteVersions
              module_function

              def call(action)
                owner, name = owner_name(action)
                return unless owner && name

                versions_for("https://github.com/#{owner}/#{name}.git")
              end

              def owner_name(action)
                owner, name, = action.split("/", 3)
                return if !owner || !name || action.start_with?("./")

                [owner, name]
              end
              private_class_method :owner_name

              def versions_for(url)
                result = Support::ProcessRunner.capture("git", "ls-remote", "--tags", url)
                return unless result.success

                result.stdout.each_line.filter_map { |line| line[TAG_LINE, 1]&.split(".")&.map(&:to_i) }.uniq
              end
              private_class_method :versions_for
            end

            # @param resolver [#call] receives `owner/name`, returns Array<Array<Integer>> or nil
            def initialize(resolver: RemoteVersions)
              @resolver = resolver
              @cache = {}
            end

            # @param action [String] owner/name
            # @return [Integer, nil] newest stable major
            def major_for(action)
              versions_for(action).map(&:first).max
            end

            # @param action [String] owner/name
            # @return [Array<Array<Integer>>] every stable release version, empty when unresolved
            def versions_for(action)
              @cache[action] ||= Array(@resolver.call(action))
            end
          end
        end
      end
    end
  end
end
