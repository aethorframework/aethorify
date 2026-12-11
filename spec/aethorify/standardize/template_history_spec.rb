# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::TemplateHistory do
  include TmpRoot

  let(:source) { "docs/swagger/v1/swagger.yaml.erb" }
  let(:vars) { { alias: "mngr", app_alias: "mngr", workspace_name: "kataxna" } }
  # What aethorify 0.1 wrote for `swagger/v1/swagger.yaml` in an app named mngr.
  let(:earlier) { %(openapi: "3.0.1"\ninfo:\n  title: "mngr API V1"\n  version: v1\npaths: {}\n) }

  describe ".earlier?" do
    it "recognises a file an earlier aethorify wrote, rendered with the app's vars" do
      expect(described_class.earlier?(source, earlier, vars:)).to be(true)
    end

    it "does not take a file the app changed for one" do
      expect(described_class.earlier?(source, earlier.sub("paths: {}", "paths:\n  /up: {}"), vars:)).to be(false)
    end

    it "does not take the version of another app for one" do
      expect(described_class.earlier?(source, earlier.sub("mngr", "core"), vars:)).to be(false)
    end

    it "is false without a file" do
      expect(described_class.earlier?(source, nil, vars:)).to be(false)
    end
  end

  describe "VERSIONS" do
    let(:sources) do
      Aethorify::Standardize::Contract::FILE_DOMAINS
        .flat_map { |domain| Aethorify::Standardize::Contract.operations_for(domain) }
        .select { |operation| operation.force_policy == :skip_existing }
        .map(&:source)
    end

    it "only has templates init writes once" do
      expect(described_class::VERSIONS.keys - sources).to be_empty
    end

    it "never lists the current template as an earlier one" do
      current = described_class::VERSIONS.select do |key, versions|
        versions.include?(File.read(File.join(Aethorify::Standardize::Templates::ROOT, key)))
      end
      expect(current.keys).to be_empty
    end
  end

  describe "in init" do
    let(:context) { Aethorify::Standardize::ApplyContext.new(root: root, vars: vars) }

    let(:operation) do
      Aethorify::Standardize::Operation
        .new(relative_path: "swagger/v1/swagger.yaml", kind: :file, source: source, force_policy: :skip_existing)
    end

    def path
      File.join(root, "swagger/v1/swagger.yaml")
    end

    def apply(body)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, body)
      Aethorify::Standardize::Applicator.apply(context, [operation])
    end

    it "replaces a file the app never changed with the current template" do
      apply(earlier)
      expect(File.read(path)).to include("openapi: 3.0.3", "JsonApiErrors")
    end

    it "keeps a file the app changed" do
      apply("openapi: 3.1.0\n")
      expect(File.read(path)).to eq("openapi: 3.1.0\n")
    end
  end
end
