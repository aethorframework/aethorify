# frozen_string_literal: true

# A capability of the specs, `search`, and its adapters: each writes config/search_<name>.yml, adds one
# gem and edits app files with the patches it is given. Each lives in a directory named after it.
module FakeCapability
  # Appends `alpha: on` to a file, and can take it out again.
  module Revertible
    extend Aethorify::Capabilities::Revertible

    module_function

    def apply(body) = body.include?("alpha: on") ? body : "#{body}alpha: on\n"
    def revert(body) = body.sub("alpha: on\n", "")
  end

  # Appends `lasting` to a file, for good.
  module Lasting
    module_function

    def apply(body) = body.include?("lasting") ? body : "#{body}lasting\n"
  end

  module_function

  # @param dir [String] the adapter's directory, named after it
  # @param gem [String] the gem it adds
  # @param patches [Hash{String => #apply}]
  # @return [Class] a Capabilities::Adapter
  def adapter(dir, gem, patches = {})
    manifest = Aethorify::Capabilities::Manifest.load(write_manifest(dir, File.basename(dir), gem))
    Class.new(Aethorify::Capabilities::Adapter) do
      const_set(:MANIFEST, manifest)
      define_method(:patches) { patches }
    end
  end

  def write_manifest(dir, name, gem)
    FileUtils.mkdir_p(File.join(dir, "templates"))
    File.write(File.join(dir, "templates", "search_#{name}.yml"), "#{name}: true\n")
    File.write(File.join(dir, "adapter.yml"), <<~YAML)
      capability: search
      adapter: #{name}
      files:
      - path: config/search_#{name}.yml
        source: search_#{name}.yml
        force: skip_existing
      gems:
        default:
        - name: #{gem}
    YAML
    dir
  end
end
