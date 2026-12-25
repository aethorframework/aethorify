# frozen_string_literal: true

RSpec.describe Aethorify::Apply::FileHistory do
  include TmpRoot

  let(:path) { "swagger/v1/swagger.yaml" }
  let(:vars) { { alias: "cart", app_alias: "cart", workspace_name: "acme" } }
  let(:earlier) { %(openapi: "3.0.1"\ninfo:\n  title: "cart API V1"\n  version: v1\npaths: {}\n) }

  describe ".earlier?" do
    it "recognises a file an earlier aethorify wrote, rendered with the app's vars" do
      expect(described_class.earlier?(path, earlier, vars:)).to be(true)
    end

    it "does not take a file the app changed for one" do
      expect(described_class.earlier?(path, earlier.sub("paths: {}", "paths:\n  /up: {}"), vars:)).to be(false)
    end

    it "does not take the version of another app for one" do
      expect(described_class.earlier?(path, earlier.sub("cart", "pay"), vars:)).to be(false)
    end

    it "is false without a file" do
      expect(described_class.earlier?(path, nil, vars:)).to be(false)
    end

    it "is false for a retired file, which init removes instead" do
      body = described_class::ENTRIES.fetch("app/operations/operation_context.rb").versions.first
      expect(described_class.earlier?("app/operations/operation_context.rb", body, vars:)).to be(false)
    end
  end

  describe ".earlier?, for the file an installer of another gem wrote" do
    let(:helper) { "spec/rails_helper.rb" }
    let(:installed) { YAML.safe_load_file(described_class::FILE).dig(helper, "upstream", "versions").first }

    it "recognises it" do
      expect(described_class.earlier?(helper, installed, vars:)).to be(true)
    end

    it "recognises it after the app reformatted it" do
      reformatted = "# frozen_string_literal: true\n\n#{installed.tr("'", '"')}"
      expect(described_class.earlier?(helper, reformatted, vars:)).to be(true)
    end

    it "does not take it for one once the app changed its code" do
      expect(described_class.earlier?(helper, "#{installed}require \"webmock/rspec\"\n", vars:)).to be(false)
    end
  end

  describe "Entry#stale?, for a binary file" do
    let(:font) { "wOF2\x00\x01\xFF\xFE".b }

    let(:entry) do
      described_class::Entry.new(
        path: "public/aethor/fonts/x.woff2",
        status: "retired",
        capability: "api_docs",
        force: "skip_existing",
        erb: false,
        versions: [font],
      )
    end

    it "recognises the bytes an earlier aethorify wrote, read as text" do
      expect(entry.stale?(font.dup.force_encoding(Encoding::UTF_8), {})).to be(true)
    end

    it "does not take other bytes for them" do
      expect(entry.stale?("wOF2\x00\x01".b, {})).to be(false)
    end
  end

  describe "Entry#stale?, for a file recorded by its digests" do
    let(:bundle) { "/* a viewer's bundle */\n" }

    let(:entry) do
      described_class::Entry.new(
        path: "public/viewer/bundle.js",
        status: "retired",
        capability: "api_docs",
        force: "skip_existing",
        erb: false,
        digests: [Digest::SHA256.hexdigest(bundle)],
      )
    end

    it "recognises the bytes an earlier aethorify wrote" do
      expect(entry.stale?(bundle, {})).to be(true)
    end

    it "does not take other bytes for them" do
      expect(entry.stale?("#{bundle}// mine\n", {})).to be(false)
    end

    it "records the viewers' bundles in file_history.yml by their digests" do
      expect(described_class.entry("public/scalar/standalone.js"))
        .to have_attributes(versions: [], digests: [/\A\h{64}\z/])
    end
  end

  describe ".retired" do
    it "lists the files a capability removes" do
      expect(described_class.retired("operations").map(&:path))
        .to include("app/operations/operation_context.rb")
    end

    it "leaves out the files of other capabilities" do
      expect(described_class.retired("operations").map(&:capability).uniq).to eq(["operations"])
    end
  end

  describe "ENTRIES" do
    let(:operations) { Aethorify::Capabilities::ADAPTERS.flat_map { |adapter| adapter::MANIFEST.operations }.uniq }
    # The files adapters of one capability write from different templates: each template is a version.
    let(:shared) { operations.map(&:relative_path).tally.select { |_path, count| count > 1 }.keys }

    it "only lists as current the files init writes once" do
      current = described_class::ENTRIES.values.reject(&:retired?).map(&:path)
      once = operations.select { |operation| operation.force_policy == :skip_existing }.map(&:relative_path)
      expect(current - once).to be_empty
    end

    it "only lists as retired the files init no longer writes" do
      retired = described_class::ENTRIES.values.select(&:retired?).map(&:path)
      expect(retired & operations.map(&:relative_path)).to be_empty
    end

    it "never lists the current template of a file as an earlier version, unless another adapter writes it too" do
      stale = operations.reject { |operation| shared.include?(operation.relative_path) }.select do |operation|
        entry = described_class::ENTRIES[operation.relative_path]
        entry && entry.versions.include?(File.read(operation.source))
      end
      expect(stale.map(&:relative_path)).to be_empty
    end
  end

  describe "in init" do
    let(:context) { Aethorify::Apply::Context.new(root: root, vars: vars) }

    let(:operation) do
      Aethorify::Apply::FileEntry.new(
        relative_path: path,
        kind: :file,
        source: Aethorify::Capabilities::ApiDocs::RswagScalar::Adapter::MANIFEST.template(
          "swagger/v1/swagger.yaml.erb",
        ),
        force_policy: :skip_existing,
      )
    end

    def target
      File.join(root, path)
    end

    def apply(body)
      FileUtils.mkdir_p(File.dirname(target))
      File.write(target, body)
      Aethorify::Apply::Applicator.apply(context, [operation])
    end

    it "replaces a file the app never changed with the current template" do
      apply(earlier)
      expect(File.read(target)).to include("openapi: 3.0.3", "JsonApiErrors")
    end

    it "keeps a file the app changed" do
      apply("openapi: 3.1.0\n")
      expect(File.read(target)).to eq("openapi: 3.1.0\n")
    end
  end
end
