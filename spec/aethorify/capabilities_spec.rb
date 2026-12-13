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

  describe ".endpoint_parts, for an app" do
    include TmpRoot

    # An api_docs adapter that documents nothing in aethor:endpoint.
    let(:bare) do
      manifest = Aethorify::Capabilities::ApiDocs::RswagScalar::Adapter::MANIFEST.with(name: "bare", default: false)
      Class.new(Aethorify::Capabilities::Adapter) { const_set(:MANIFEST, manifest) }
    end

    before do
      stub_const("Aethorify::Capabilities::ADAPTERS", described_class::ADAPTERS + [bare])
    end

    it "lists the parts of the adapters the app chose" do
      File.write(File.join(root, ".aethorify.yml"), "adapters:\n  api_docs: bare\n")
      expect(described_class.endpoint_parts(root)).not_to include(:openapi_schemas, :request_spec)
    end

    it "lists the parts of the defaults when the app chose none" do
      expect(described_class.endpoint_parts(root)).to include(:openapi_schemas, :request_spec)
    end
  end

  describe ".gems_besides" do
    it "lists the gems of the adapters of the other capabilities" do
      expect(described_class.gems_besides("api_docs", nil) & %w[rspec-rails rswag-api]).to eq(["rspec-rails"])
    end
  end

  describe "ADAPTERS" do
    let(:constraints) do
      gems = described_class::ADAPTERS.flat_map { |adapter| adapter::MANIFEST.gems.values.flatten }
      gems.group_by { |gem| gem.fetch(:name) }.transform_values { |list| list.map { |gem| gem[:constraint] }.uniq }
    end

    # Catalog.constraints keeps one constraint per gem: two adapters with different ones would lose one.
    it "gives each gem the same constraint in every adapter that adds it" do
      expect(constraints.select { |_name, list| list.size > 1 }).to be_empty
    end
  end

  describe ".gem_constraints" do
    it "lists the gems of every adapter with their constraint" do
      expect(described_class.gem_constraints)
        .to include("rspec-rails" => "~> 8.0", "aethorify" => "~> 0.1", "lefthook" => nil)
    end
  end
end
