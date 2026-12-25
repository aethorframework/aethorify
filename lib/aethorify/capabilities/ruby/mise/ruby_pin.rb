# frozen_string_literal: true

require "find"

module Aethorify
  module Capabilities
    module Ruby
      module Mise
        # Surgical Ruby-pin rewrites for Gemfile, mise.toml, and Dockerfiles.
        module RubyPin
          # Ensures Gemfile reads ruby from .ruby-version.
          class Gemfile
            ANY_RUBY = /^\s*ruby\s+.*$/
            EXISTING = /^\s*ruby\s+file:\s*["']\.ruby-version["']/
            LINE = 'ruby file: ".ruby-version"'

            class << self
              # @param body [String]
              # @return [String]
              def apply(body)
                return body if body.match?(EXISTING)
                return body.sub(ANY_RUBY, LINE) if body.match?(ANY_RUBY)

                insert_line(body)
              end

              private

              def insert_line(body)
                return body.sub(/^(source\s+.*\n)/, "\\1\n#{LINE}\n") if body.match?(/^source\s+/)

                "#{LINE}\n#{body}"
              end
            end
          end

          # Ensures mise.toml uses idiomatic .ruby-version and has no [tools] ruby pin.
          class Mise
            COMPILE_ASSIGNMENT = /ruby\.compile\s*=/
            EMPTY_TOOLS = /^\[tools\]\s*\n(?:[ \t]*\n)*(?=\[|\z)/
            IDIOMATIC = "idiomatic_version_file_enable_tools"
            TOOLS_RUBY = /^\s*ruby\s*=\s*["'][^"']*["']\s*\n/

            class << self
              # @param body [String]
              # @return [String]
              def apply(body)
                ensure_settings(strip_tools_ruby(body))
              end

              private

              def strip_tools_ruby(body)
                without_ruby = body.gsub(TOOLS_RUBY, "")
                without_ruby.gsub(EMPTY_TOOLS, "")
              end

              def ensure_settings(body)
                additions = settings_additions(body)
                return body if additions.empty?
                return insert_into_settings(body, additions) if body.match?(/^\[settings\]\s*$/)

                "#{body.rstrip}\n\n[settings]\n#{additions.join("\n")}\n"
              end

              def settings_additions(body)
                additions = []
                additions << 'idiomatic_version_file_enable_tools = ["ruby"]' unless body.include?(IDIOMATIC)
                additions << "ruby.compile = false" unless body.match?(COMPILE_ASSIGNMENT)
                additions
              end

              def insert_into_settings(body, additions)
                body.sub(/^\[settings\]\s*$/, "[settings]\n#{additions.join("\n")}")
              end
            end
          end

          # Aligns the Dockerfile ARG/FROM with `.ruby-version`: `ARG RUBY_VERSION` without a default, and
          # a FROM that is still a valid image when the build arg is missing:
          #
          #   FROM docker.io/library/ruby:${RUBY_VERSION:-slim}${RUBY_VERSION:+-slim}
          #
          # With the build arg it is `ruby:4.0.10-slim`; without it, `ruby:slim`, and `bundle install`
          # then stops because the Gemfile reads its Ruby from `.ruby-version`. A FROM that needs the build
          # arg to be valid (`ruby:$RUBY_VERSION-slim`) fails BuildKit's InvalidDefaultArgInFrom check,
          # which the `# check=error=true` of the Rails Dockerfile turns into a build error.
          class Dockerfile
            BARE_ARG = /^ARG RUBY_VERSION\s*$/
            DEFAULTED_ARG = /^ARG RUBY_VERSION=.*$/
            HARDCODED_FROM = %r{^FROM\s+(?:docker\.io/library/)?ruby:\d[\w.-]*}
            # The COPY before `bundle install`: the Gemfile reads its Ruby from .ruby-version (`ruby file:`),
            # so the file has to be in the image with it.
            GEMFILE_COPY = /
              ^(?<copy>COPY\s+(?:--\S+\s+)*Gemfile\s+Gemfile\.lock)
              (?<rest>(?!.*\.ruby-version)\s+[^\n]*)$
            /x
            # `ruby:$RUBY_VERSION-slim`, `ruby:${RUBY_VERSION}`, `ruby:${RUBY_VERSION:?}-slim`, or a version
            # default (`${RUBY_VERSION:-3.3}`); the aligned form, whose default is a variant, is left alone.
            LOOSE_VAR = /ruby:(?:\$RUBY_VERSION\b|\$\{RUBY_VERSION(?::\?[^}]*|:-\d[^}]*)?\})(?<variant>-[a-z][\w.]*)?/

            class << self
              # @param body [String]
              # @return [String]
              def apply(body)
                rewritten = drop_arg_default(body)
                rewritten = replace_hardcoded_from(rewritten)
                rewritten = require_version_var(rewritten)
                rewritten = copy_ruby_version(rewritten)
                ensure_arg(rewritten)
              end

              private

              def drop_arg_default(body)
                body.gsub(DEFAULTED_ARG, "ARG RUBY_VERSION")
              end

              def replace_hardcoded_from(body)
                body.gsub(HARDCODED_FROM) { |from| required_from(from) }
              end

              def required_from(from)
                suffix = from[/\s+AS\s+\S+/i].to_s
                "FROM docker.io/library/#{image("-slim")}#{suffix}"
              end

              def require_version_var(body)
                body.gsub(LOOSE_VAR) { image(Regexp.last_match[:variant]) }
              end

              def copy_ruby_version(body)
                body.gsub(GEMFILE_COPY) do
                  match = Regexp.last_match
                  "#{match[:copy]} .ruby-version#{match[:rest]}"
                end
              end

              # @param variant [String, nil] e.g. `-slim`
              # @return [String] the ruby image that follows RUBY_VERSION and stays valid without it
              def image(variant)
                return "ruby:${RUBY_VERSION:-latest}" unless variant

                "ruby:${RUBY_VERSION:-#{variant.delete_prefix("-")}}${RUBY_VERSION:+#{variant}}"
              end

              def ensure_arg(body)
                return body if body.match?(BARE_ARG)
                return body unless body.match?(/FROM\s+.*ruby/)

                body.sub(/^FROM\s+.*ruby/) { "ARG RUBY_VERSION\n#{Regexp.last_match[0]}" }
              end
            end
          end

          # Warn-only scan for leftover hardcoded MRI versions.
          class Scanner
            PATTERN = /ruby\s+["']\d|FROM ruby:\d|RUBY_VERSION=\d|ruby\s*=\s*["']\d/
            SKIP_NAMES = %w[.ruby-version Gemfile.lock].freeze
            SKIP_SEGMENTS = %w[.git vendor node_modules tmp log coverage .bundle].freeze

            class << self
              # @param root [String]
              # @return [Array<String>] relative paths that still hardcode a version
              def hits(root)
                prefix = root.end_with?("/") ? root : "#{root}/"
                matching_files(root).map { |path| path.delete_prefix(prefix) }
              end

              private

              def matching_files(root)
                found = []
                Find.find(root) { |path| collect_hit(found, root, path) }
                found
              end

              def collect_hit(found, root, path)
                return Find.prune if prune?(root, path)
                return unless pin_file?(path)

                found << path
              end

              def pin_file?(path)
                File.file?(path) && !SKIP_NAMES.include?(File.basename(path)) && contains_pin?(path)
              end

              def prune?(root, path)
                return false unless File.directory?(path)
                return false if File.expand_path(path) == File.expand_path(root)

                SKIP_SEGMENTS.include?(File.basename(path))
              end

              def contains_pin?(path)
                File.foreach(path, encoding: "UTF-8") { |line| return true if line.match?(PATTERN) }
                false
              rescue ArgumentError, Encoding::InvalidByteSequenceError
                false
              end
            end
          end
        end
      end
    end
  end
end
