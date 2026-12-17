# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Service::AethorYml::Validation do
  let(:valid) do
    <<~YAML
      apiVersion: aethorframework.org/v1
      kind: Service
      metadata:
        name: orders
      spec:
        runtime: rails
    YAML
  end

  describe ".errors" do
    it "accepts the minimal manifest" do
      expect(described_class.errors(valid)).to be_empty
    end

    it "accepts the manifest `init` writes" do
      template = File.read(
        File.join(Aethorify::Capabilities::Service::AethorYml::Adapter::MANIFEST.dir, "templates/aethor.yml.erb"),
      )
      expect(described_class.errors(Aethorify::Apply::TemplateBody.render_erb(template, { app_alias: "orders" })))
        .to be_empty
    end

    it "accepts the display name of service v1.2" do
      expect(described_class.errors(valid.sub("name: orders", "name: orders\n  displayName: Orders"))).to be_empty
    end

    it "rejects an empty display name" do
      expect(described_class.errors(valid.sub("name: orders", "name: orders\n  displayName: \"\"")))
        .to contain_exactly(a_string_starting_with("/metadata/displayName:"))
    end

    it "rejects a key the schema does not know" do
      expect(described_class.errors("#{valid}  surprise: 1\n"))
        .to contain_exactly(a_string_starting_with("/spec/surprise:"))
    end

    it "names where a value is wrong" do
      expect(described_class.errors(valid.sub("orders", "Orders_1")))
        .to contain_exactly(a_string_starting_with("/metadata/name:"))
    end

    it "rejects text that is not YAML" do
      expect(described_class.errors("spec: [")).to contain_exactly(a_string_starting_with("/: not valid YAML"))
    end
  end
end
