# frozen_string_literal: true

# A capability of the specs (FakeCapability) with two adapters: `alpha`, which the app had, and `beta`,
# which replaces it.
RSpec.describe Aethorify::Capabilities::Switch do
  include TmpRoot

  let(:app_root) { File.join(root, "app") }
  let(:context) { Aethorify::Apply::Context.new(root: app_root, vars: {}) }
  let(:beta) { FakeCapability.adapter(File.join(root, "beta"), "beta-client") }

  let(:alpha) do
    FakeCapability.adapter(
      File.join(root, "alpha"),
      "alpha-client",
      { "config/search.rb" => FakeCapability::Revertible },
    )
  end

  def app_file(relative)
    File.read(File.join(app_root, relative))
  end

  def switch
    adapter = beta.new(context)
    adapter.warnings(adapter.apply)
  end

  before do
    stub_const("Aethorify::Capabilities::ADAPTERS", [alpha, beta])
    FileUtils.mkdir_p(File.join(app_root, "config"))
    File.write(File.join(app_root, "Gemfile"), %(source "https://rubygems.org"\n\ngem "rails"\n))
    File.write(File.join(app_root, "config/search.rb"), "# search\n")
  end

  describe "an app that had the other adapter" do
    before do
      alpha.new(context).apply
    end

    it "removes the gems only the other adapter added" do
      switch
      expect(app_file("Gemfile")).not_to include("alpha-client")
    end

    it "adds its own gems" do
      switch
      expect(app_file("Gemfile")).to include(%(gem "beta-client"))
    end

    it "undoes the edits of the other adapter that can be undone" do
      switch
      expect(app_file("config/search.rb")).to eq("# search\n")
    end

    it "removes the files of the other adapter" do
      switch
      expect(File).not_to exist(File.join(app_root, "config/search_alpha.yml"))
    end

    it "is not present until it applies" do
      expect(beta.new(context)).not_to be_present
    end
  end

  describe "an app that had the other adapter, with an edit that cannot be undone" do
    let(:alpha) do
      FakeCapability.adapter(
        File.join(root, "alpha"),
        "alpha-client",
        { "config/search.rb" => FakeCapability::Lasting },
      )
    end

    before do
      alpha.new(context).apply
    end

    it "keeps the edit" do
      switch
      expect(app_file("config/search.rb")).to include("lasting")
    end

    it "warns that the edit stays" do
      expect(switch).to eq(["config/search.rb keeps the edits of search/alpha; review them"])
    end
  end

  describe "an app that never had the other adapter" do
    before do
      File.write(File.join(app_root, "Gemfile"), %(source "https://rubygems.org"\n\ngem "alpha-client"\n))
    end

    it "keeps the gems the other adapter would add" do
      switch
      expect(app_file("Gemfile")).to include(%(gem "alpha-client"))
    end

    it "warns about nothing" do
      expect(switch).to be_empty
    end
  end

  describe "an app that changed the files of the other adapter" do
    before do
      alpha.new(context).apply
      File.write(File.join(app_root, "config/search_alpha.yml"), "alpha: tuned\n")
    end

    it "keeps the gems of the other adapter" do
      switch
      expect(app_file("Gemfile")).to include(%(gem "alpha-client"))
    end

    it "keeps its edits" do
      switch
      expect(app_file("config/search.rb")).to include("alpha: on")
    end
  end

  describe "an app with an earlier version of the other adapter's file" do
    let(:earlier) do
      Aethorify::Apply::FileHistory::Entry.new(
        path: "config/search_alpha.yml",
        status: "current",
        capability: "search",
        force: nil,
        erb: false,
        versions: ["alpha: v0\n"],
      )
    end

    before do
      stub_const("Aethorify::Apply::FileHistory::ENTRIES", { earlier.path => earlier })
      alpha.new(context).apply
      File.write(File.join(app_root, earlier.path), "alpha: v0\n")
    end

    it "removes the file" do
      switch
      expect(File).not_to exist(File.join(app_root, earlier.path))
    end

    it "removes the gems only the other adapter added" do
      switch
      expect(app_file("Gemfile")).not_to include("alpha-client")
    end
  end

  describe "#gems" do
    it "keeps a gem an adapter of another capability declares" do
      expect(described_class.new(beta.new(context), [alpha.new(context)], ["alpha-client"]).gems).to be_empty
    end
  end
end
