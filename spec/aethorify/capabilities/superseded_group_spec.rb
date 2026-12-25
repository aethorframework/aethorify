# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::SupersededGroup do
  subject(:group) { described_class.new(paths: %w[a.rb b.rb], loads: %w[c.js], by: %w[new.rb]) }

  # An app that has +present+ and changed +changed+ of them.
  def app(present: %w[a.rb b.rb c.js], changed: [])
    files = instance_double(Aethorify::Capabilities::AppFiles)
    { file?: present, changed_since_written?: changed }.each do |name, paths|
      allow(files).to receive(name).and_invoke(paths.method(:include?))
    end
    files
  end

  describe ".from" do
    it "reads a `superseded:` entry of adapter.yml" do
      expect(described_class.from({ paths: %w[a.rb], by: %w[new.rb] }))
        .to eq(described_class.new(paths: %w[a.rb], loads: [], by: %w[new.rb]))
    end
  end

  describe "#hold" do
    it "is nil while the app changed none of its files" do
      expect(group.hold(app)).to be_nil
    end

    it "keeps every file of the group the app has, and the files they load, when it changed one" do
      expect(group.hold(app(changed: %w[a.rb])))
        .to have_attributes(changed: %w[a.rb], paths: %w[a.rb b.rb c.js], by: %w[new.rb])
    end

    it "is nil when the app changed only a file the group loads" do
      expect(group.hold(app(changed: %w[c.js]))).to be_nil
    end

    it "lists only the files the app has" do
      expect(group.hold(app(present: %w[a.rb c.js], changed: %w[a.rb])).paths).to eq(%w[a.rb c.js])
    end
  end

  describe "the groups of the adapters" do
    let(:superseded) { Aethorify::Capabilities::ADAPTERS.flat_map { |adapter| adapter::MANIFEST.superseded } }

    it "name only files an earlier aethorify wrote and no longer writes" do
      paths = superseded.flat_map { |entry| entry.paths + entry.loads }
      expect(paths.reject { |path| Aethorify::Apply::FileHistory.entry(path)&.retired? }).to be_empty
    end

    it "are replaced by files their adapter writes" do
      Aethorify::Capabilities::ADAPTERS.each do |adapter|
        manifest = adapter::MANIFEST
        expect(manifest.superseded.flat_map(&:by) - manifest.files.map(&:path)).to be_empty
      end
    end
  end

  describe Aethorify::Capabilities::SupersededHold do
    subject(:hold) { described_class.new(changed: %w[a.rb], paths: %w[a.rb b.rb], by: %w[new.rb]) }

    it "withholds the files it keeps and the ones that replace them" do
      expect(hold.withheld).to eq(%w[a.rb b.rb new.rb])
    end

    it "names the file the app changed, what init did not write and the way out" do
      expect(hold.message.lines.first).to start_with(
        "init kept the files an earlier aethorify wrote, since the app changed a.rb, and did not write new.rb",
      ).and(include("run aethorify init again"))
    end

    it "lists the files it keeps, one on each line" do
      expect(hold.message.lines.drop(1).map(&:strip)).to eq(["- a.rb", "- b.rb"])
    end

    it "gives the tools that read init its files and the ones the app changed" do
      expect(hold.to_h).to eq(paths: %w[a.rb b.rb], changed: %w[a.rb])
    end
  end
end
