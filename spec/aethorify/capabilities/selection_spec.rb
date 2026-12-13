# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Selection do
  include TmpRoot

  let(:adapters) { Aethorify::Capabilities::ADAPTERS }
  let(:scalar) { Aethorify::Capabilities::ApiDocs::RswagScalar::Adapter }
  let(:rapidoc) { Aethorify::Capabilities::ApiDocs::RswagRapidoc::Adapter }
  let(:capabilities) { Aethorify::Capabilities::DEFAULTS.map { |adapter| adapter::MANIFEST.capability } }

  def classes
    described_class.new(adapters, root).classes
  end

  def choose(body)
    File.write(File.join(root, ".aethorify.yml"), body)
  end

  describe "#classes" do
    it "picks the default of each capability without .aethorify.yml" do
      expect(classes).to eq(Aethorify::Capabilities::DEFAULTS)
    end

    it "picks the adapter marked default: true over the others" do
      expect(classes).to include(scalar)
    end

    it "picks the adapter .aethorify.yml names" do
      choose("adapters:\n  api_docs: rswag_rapidoc\n")
      expect(classes & [scalar, rapidoc]).to eq([rapidoc])
    end

    it "keeps one adapter per capability, in init order" do
      choose("adapters:\n  api_docs: rswag_rapidoc\n")
      expect(classes.map { |adapter| adapter::MANIFEST.capability }).to eq(capabilities)
    end

    it "picks the defaults when .aethorify.yml has no adapters" do
      choose("# nothing yet\n")
      expect(classes).to eq(Aethorify::Capabilities::DEFAULTS)
    end

    it "rejects an unknown capability" do
      choose("adapters:\n  search: elastic\n")
      expect { classes }.to raise_error(Aethorify::Capabilities::Error, /unknown capability search/)
    end

    it "rejects an adapter the capability does not have, naming the ones it has" do
      choose("adapters:\n  api_docs: redoc\n")
      expect { classes }.to raise_error(Aethorify::Capabilities::Error, /rswag_scalar, rswag_rapidoc/)
    end

    it "rejects adapters that are not a map" do
      choose("adapters:\n- rswag_rapidoc\n")
      expect { classes }.to raise_error(Aethorify::Capabilities::Error, /must map each capability/)
    end

    it "rejects a file that is not YAML" do
      choose("adapters: [\n")
      expect { classes }.to raise_error(Aethorify::Capabilities::Error, /\.aethorify\.yml/)
    end
  end
end
