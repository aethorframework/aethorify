# frozen_string_literal: true

RSpec.describe Aethorify::RailsCli do
  subject(:rails) { described_class.new }

  describe "#installed?" do
    it "is true when the check run outside the current bundle succeeds" do
      allow(Aethorify::ProcessRunner).to receive(:capture).and_return(ToolResult.ok)
      expect(rails.installed?).to be(true)
    end

    it "is false when the check run outside the current bundle fails" do
      allow(Aethorify::ProcessRunner).to receive(:capture).and_return(ToolResult.failed)
      expect(rails.installed?).to be(false)
    end
  end

  describe "INSTALL" do
    it "installs Rails without its documentation" do
      expect(described_class::INSTALL).to eq(%w[gem install rails --no-document])
    end
  end

  describe "#unsupported" do
    it "returns the flags missing from `rails new --help`" do
      help = "[--skip-kamal]  # Skip Kamal setup\n[--database=DATABASE]\n"
      allow(Aethorify::ProcessRunner).to receive(:capture).and_return(ToolResult.ok(help))
      expect(rails.unsupported(%w[--skip-kamal --database=postgresql --skip-solid])).to eq(%w[--skip-solid])
    end
  end

  describe "#new_app" do
    before do
      allow(Aethorify::ProcessRunner).to receive(:stream).and_return(true)
    end

    it "is true when rails new succeeds" do
      expect(rails.new_app("billing", %w[--api], chdir: "/work")).to be(true)
    end

    it "streams rails new in the given directory" do
      rails.new_app("billing", %w[--api], chdir: "/work")
      expect(Aethorify::ProcessRunner)
        .to have_received(:stream)
        .with(anything, "-e", anything, "new", "billing", "--api", chdir: "/work")
    end
  end
end
