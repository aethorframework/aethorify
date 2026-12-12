# frozen_string_literal: true

RSpec.describe Aethorify::CLI::RailsCli do
  subject(:rails) { described_class.new }

  describe "#installed?" do
    it "is true when the check run outside the current bundle succeeds" do
      allow(Aethorify::Support::ProcessRunner).to receive(:capture).and_return(ToolResult.ok)
      expect(rails.installed?).to be(true)
    end

    it "is false when the check run outside the current bundle fails" do
      allow(Aethorify::Support::ProcessRunner).to receive(:capture).and_return(ToolResult.failed)
      expect(rails.installed?).to be(false)
    end
  end

  describe "INSTALL" do
    it "installs the newest Rails inside the supported range, without its documentation" do
      expect(described_class::INSTALL).to eq(["gem", "install", "rails", "--version", "~> 8.0", "--no-document"])
    end
  end

  describe "REQUIREMENT" do
    it "limits the installed check to the supported range" do
      expect(described_class::INSTALLED).to include(%("railties", "~> 8.0"))
    end

    it "runs the newest rails inside the supported range" do
      expect(described_class::LOAD_RAILS.last).to include(%(Gem.bin_path("railties", "rails", "~> 8.0")))
    end
  end

  describe "#unsupported" do
    it "returns the flags missing from `rails new --help`" do
      help = "[--skip-kamal]  # Skip Kamal setup\n[--database=DATABASE]\n"
      allow(Aethorify::Support::ProcessRunner).to receive(:capture).and_return(ToolResult.ok(help))
      expect(rails.unsupported(%w[--skip-kamal --database=postgresql --skip-solid])).to eq(%w[--skip-solid])
    end

    context "when `rails new --help` does not run" do
      let(:missing) { "specification.rb:1467: Could not find 'minitest' (>= 5.1) (Gem::MissingSpecError)" }

      before do
        allow(Aethorify::Support::ProcessRunner)
          .to receive(:capture)
          .and_return(ToolResult.failed("#{missing}\n\tfrom rubygems.rb:1\n"))
      end

      it "explains why with the first line of the error" do
        expect { rails.unsupported(%w[--api]) }
          .to raise_error(described_class::Error, "could not run `rails new --help`: #{missing}")
      end
    end
  end

  describe "#new_app" do
    before do
      allow(Aethorify::Support::ProcessRunner).to receive(:stream).and_return(true)
    end

    it "is true when rails new succeeds" do
      expect(rails.new_app("billing", %w[--api], chdir: "/work")).to be(true)
    end

    it "streams rails new in the given directory" do
      rails.new_app("billing", %w[--api], chdir: "/work")
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:stream)
        .with(anything, "-e", anything, "new", "billing", "--api", chdir: "/work")
    end
  end
end
