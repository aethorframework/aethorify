# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities do
  describe ".labels" do
    it "names each default adapter after its capability" do
      expect(described_class.labels).to start_with("container/docker", "ruby/mise", "quality/rspec_rubocop")
    end

    it "has one adapter per capability" do
      capabilities = described_class.labels.map { |label| label.split("/").first }
      expect(capabilities).to eq(capabilities.uniq)
    end
  end

  describe "DEFAULTS" do
    it "has a template for every file of every manifest" do
      missing = described_class::DEFAULTS.flat_map { |adapter| adapter::MANIFEST.operations }
        .reject { |operation| File.file?(operation.source) }
      expect(missing.map(&:relative_path)).to be_empty
    end

    it "writes each app file from one adapter only" do
      paths = described_class::DEFAULTS.flat_map { |adapter| adapter::MANIFEST.files.map(&:path) }
      expect(paths).to eq(paths.uniq)
    end
  end

  describe ".endpoint_parts" do
    it "lists what aethor:endpoint writes, from the quality, operations, api and api_docs adapters" do
      expect(described_class.endpoint_parts)
        .to eq(%i[class_comments operations blueprint contracts controller routes openapi_schemas request_spec])
    end
  end

  describe ".gem_constraints" do
    it "lists the gems of every adapter with their constraint" do
      expect(described_class.gem_constraints)
        .to include("rspec-rails" => "~> 8.0", "aethorify" => "~> 0.1", "lefthook" => nil)
    end
  end
end
