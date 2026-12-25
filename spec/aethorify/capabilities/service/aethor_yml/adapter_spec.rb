# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Service::AethorYml::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:context) { Aethorify::Apply::Context.new(root: root, vars: { alias: "orders", workspace_name: "shop" }) }
  let(:manifest_path) { File.join(root, "aethor.yml") }
  let(:document) { YAML.safe_load_file(manifest_path) }

  def swagger(*versions)
    versions.each do |version|
      FileUtils.mkdir_p(File.join(root, "swagger", version))
      File.write(File.join(root, "swagger", version, "swagger.yaml"), "openapi: 3.0.1\n")
    end
  end

  describe "#apply" do
    let(:data) do
      <<~YAML
        apiVersion: aethorframework.org/v1
        kind: Service
        metadata:
          name: orders
        spec:
          runtime: rails
          http:
            port: 4000
      YAML
    end

    it "writes the manifest with the alias of the app" do
      swagger("v1")
      adapter.apply
      expect(document).to include("kind" => "Service", "metadata" => { "name" => "orders" })
    end

    it "points `spec.api` at v1 while the app has no document yet" do
      adapter.apply
      expect(document.dig("spec", "api", "openapi")).to eq("/api-docs/v1/swagger.yaml")
    end

    it "points `spec.api` at the documents the app has" do
      swagger("v1", "v10", "v2")
      adapter.apply
      expect(document.dig("spec", "api", "versions").map { |version| version["name"] }).to eq(%w[v1 v2 v10])
    end

    it "leaves the file as the operator left it, but for `spec.api`" do
      swagger("v1")
      File.write(manifest_path, data)
      adapter.apply
      expect(document.dig("spec", "http")).to eq("port" => 4000)
    end

    it "writes nothing on a dry run" do
      dry = described_class.new(Aethorify::Apply::Context.new(root: root, mode: :dry_run, vars: { alias: "orders" }))
      dry.apply
      expect(File).not_to exist(manifest_path)
    end
  end

  describe "#present?" do
    before do
      swagger("v1")
    end

    it "is false without the file" do
      expect(adapter.present?).to be(false)
    end

    it "is true once applied" do
      adapter.apply
      expect(adapter.present?).to be(true)
    end

    it "is false again when the app gets a new version" do
      adapter.apply
      swagger("v2")
      expect(adapter.present?).to be(false)
    end
  end

  describe "#warnings" do
    before do
      swagger("v1")
    end

    it "has none for the file `init` writes" do
      report = adapter.apply
      expect(adapter.warnings(report)).to be_empty
    end

    it "reports what the schema rejects" do
      adapter.apply
      File.write(manifest_path, File.read(manifest_path).sub("rails", "node"))
      expect(adapter.warnings(nil)).to contain_exactly(a_string_starting_with("aethor.yml /spec/runtime:"))
    end
  end

  describe "#standing_warnings" do
    before do
      swagger("v1")
      adapter.apply
    end

    it "has none for the file `init` writes" do
      expect(adapter.standing_warnings).to be_empty
    end

    it "reports what the schema rejects while the adapter is present" do
      File.write(manifest_path, File.read(manifest_path).sub("rails", "node"))
      expect([adapter.present?, adapter.standing_warnings])
        .to match([true, [a_string_starting_with("aethor.yml /spec/runtime:")]])
    end

    it "has none without the file" do
      FileUtils.rm_f(manifest_path)
      expect(adapter.standing_warnings).to be_empty
    end
  end
end
