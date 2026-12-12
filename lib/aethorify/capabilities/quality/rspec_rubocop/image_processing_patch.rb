# frozen_string_literal: true

module Aethorify
  module Capabilities
    module Quality
      module RspecRubocop
        # Moves the `image_processing` line that `rails new` writes (`"~> 1.2"`) to the 2.x series:
        # 1.x has critical advisories (GHSA-jm85-wxjw-3vv5, GHSA-v99p-m5vm-fqqc) that bundler-audit
        # reports on the first push. 2.x no longer brings an image processor, so it also declares
        # `ruby-vips`, the one Active Storage uses by default, with `require: false`: Active Storage
        # loads it, and the libvips system library, only to process a variant. An app without the line,
        # on another series, or that already declares `ruby-vips` is left as it is.
        class ImageProcessingPatch
          RAILS_LINE = /^(?<indent>[ \t]*)gem ["']image_processing["'], ["']~> 1\.\d+["'][^\n]*\n/
          # The constraints written here are the catalog's: `init` then pins them to the resolved minor.
          REPLACEMENT = <<~RUBY
            %<indent>sgem "image_processing", "~> 2.0"
            %<indent>s# image_processing 2 brings no processor; Active Storage uses ruby-vips by default and loads it,
            %<indent>s# with the libvips system library, only to process a variant.
            %<indent>sgem "ruby-vips", "~> 2.0", require: false
          RUBY
          RUBY_VIPS = /^\s*gem\s+["']ruby-vips["']/

          class << self
            # @param body [String] a Gemfile
            # @return [String]
            def apply(body)
              return body if body.match?(RUBY_VIPS)

              body.sub(RAILS_LINE) { format(REPLACEMENT, indent: Regexp.last_match[:indent]) }
            end
          end
        end
      end
    end
  end
end
