# frozen_string_literal: true

require_relative "../../adapter"
require_relative "ruby_pin"

module Aethorify
  module Capabilities
    module Ruby
      module Mise
        # The ruby capability with mise: `.ruby-version` stays the one pin of the Ruby version, and
        # mise.toml, the Gemfile (`ruby file:`) and the Dockerfiles read it. `.ruby-version` itself is
        # never written.
        class Adapter < Capabilities::Adapter
          DOCKERFILES = %w[Dockerfile Dockerfile.dev Dockerfile.review].freeze
          MANIFEST = Manifest.load(__dir__)
          MISE = "mise.toml"

          # @return [Symbol, nil]
          def ready_error
            :missing_gemfile unless app.file?(GEMFILE)
          end

          # @return [Boolean] whether mise.toml exists and the Gemfile reads `.ruby-version`
          def present?
            app.file?(GEMFILE) && app.file?(MISE) && app.read(GEMFILE).match?(RubyPin::Gemfile::EXISTING)
          end

          # @param report [Apply::Report]
          # @return [Array<String>] the files that still name a Ruby version of their own
          def warnings(report)
            super + RubyPin::Scanner.hits(context.root).map { |relative| "Hardcoded Ruby pin in #{relative}" }
          end

          private

          def extra_outcomes
            dockerfiles = DOCKERFILES.select { |name| app.file?(name) }
            [mise_outcome, app.rewrite(GEMFILE, RubyPin::Gemfile)] +
              dockerfiles.map { |name| app.rewrite(name, RubyPin::Dockerfile) }
          end

          # An app without mise.toml gets the template; one with it keeps it, with its Ruby line
          # pointed at `.ruby-version`.
          def mise_outcome
            return app.rewrite(MISE, RubyPin::Mise) if app.file?(MISE)

            entry = Apply::FileEntry.new(relative_path: MISE, kind: :file, source: manifest.template(MISE))
            Apply::Applicator.apply(context, [entry]).outcomes.first
          end
        end
      end
    end
  end
end
