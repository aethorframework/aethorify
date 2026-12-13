# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Api::JsonApi::AutoloadLibPatch do
  describe ".apply" do
    it "adds generators to the ignored directories" do
      body = "    config.autoload_lib(ignore: %w[assets tasks])\n"
      expect(described_class.apply(body)).to eq("    config.autoload_lib(ignore: %w[assets tasks generators])\n")
    end

    it "leaves a list that already ignores generators" do
      body = "    config.autoload_lib(ignore: %w[assets generators tasks])\n"
      expect(described_class.apply(body)).to eq(body)
    end

    it "leaves an application that does not call autoload_lib with ignore" do
      body = "    config.load_defaults 8.1\n"
      expect(described_class.apply(body)).to eq(body)
    end
  end
end
