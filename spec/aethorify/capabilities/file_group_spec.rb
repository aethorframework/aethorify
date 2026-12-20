# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::FileGroup do
  subject(:group) { described_class.new(paths: %w[a.rb b.rb c.rb]) }

  def file(path, changed:)
    instance_double(Aethorify::Capabilities::ManifestFile, path:, changed_by?: changed)
  end

  let(:app) { instance_double(Aethorify::Capabilities::AppFiles) }

  describe "#hold" do
    it "lets init update the group when the app changed none of its files" do
      files = %w[a.rb b.rb c.rb].map { |path| file(path, changed: false) }
      expect(group.hold(files, app)).to be_nil
    end

    it "lets init leave alone a group whose files the app changed all" do
      files = %w[a.rb b.rb c.rb].map { |path| file(path, changed: true) }
      expect(group.hold(files, app)).to be_nil
    end

    it "holds the whole group when the app changed some of its files" do
      files = [file("a.rb", changed: true), file("b.rb", changed: false), file("c.rb", changed: false)]
      expect(group.hold(files, app)).to have_attributes(changed: %w[a.rb], paths: %w[a.rb b.rb c.rb])
    end

    it "looks only at the files of the group" do
      files = [file("a.rb", changed: false), file("other.rb", changed: true)]
      expect(group.hold(files, app)).to be_nil
    end
  end

  describe "the groups of the adapters" do
    let(:groups) do
      [
        Aethorify::Capabilities::ApiDocs::RswagScalar::Adapter,
        Aethorify::Capabilities::ApiDocs::RswagRapidoc::Adapter,
      ].map { |adapter| adapter::MANIFEST.groups.flat_map(&:paths) }
    end

    it "name only files their adapter writes" do
      strays = Aethorify::Capabilities::ADAPTERS.flat_map do |adapter|
        manifest = adapter::MANIFEST
        manifest.groups.flat_map(&:paths) - manifest.files.map(&:path)
      end
      expect(strays).to be_empty
    end

    it "include the docs page in both api_docs adapters" do
      expect(groups).to all(include("app/controllers/docs_controller.rb", "app/views/docs/index.html.erb"))
    end
  end

  describe "#without" do
    it "drops the files a manifest omits" do
      expect(group.without(%w[b.rb])).to eq(described_class.new(paths: %w[a.rb c.rb]))
    end

    it "is nil when fewer than two files are left" do
      expect(group.without(%w[a.rb b.rb])).to be_nil
    end
  end

  describe Aethorify::Capabilities::Hold do
    let(:hold) { described_class.new(changed: %w[a.rb], paths: %w[a.rb b.rb]) }

    it "names the one the app changed and the way out" do
      expect(hold.message.lines.first).to start_with(
        "init left these files as they are: they only work together, and the app changed a.rb. " \
        "To update them, delete them and run aethorify init again",
      )
    end

    it "lists the files of the group, one on each line" do
      expect(hold.message.lines.drop(1).map(&:strip)).to eq(["- a.rb", "- b.rb"])
    end
  end
end
