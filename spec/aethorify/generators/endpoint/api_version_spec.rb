# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/api_version"

RSpec.describe Aethorify::Generators::Endpoint::ApiVersion do
  describe ".problem" do
    %w[v1 v2 v10].each do |version|
      it "accepts #{version}" do
        expect(described_class.problem(version)).to be_nil
      end
    end

    ["1", "v0", "v1.1", "V1", "version1", "", nil].each do |version|
      it "rejects #{version.inspect}" do
        expect(described_class.problem(version)).to start_with("unknown API version")
      end
    end
  end

  describe ".document" do
    it "names the OpenAPI document of a version" do
      expect(described_class.document("v2")).to eq("v2/swagger.yaml")
    end
  end

  describe ".metadata" do
    it "has none for the first version, whose document is rswag's default" do
      expect(described_class.metadata("v1")).to be_nil
    end

    it "sends the spec of another version to its document" do
      expect(described_class.metadata("v2")).to eq('openapi_spec: "v2/swagger.yaml"')
    end
  end
end
