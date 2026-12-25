# frozen_string_literal: true

RSpec.describe Aethorify::CLI::GemSetup do
  include TmpRoot

  subject(:setup) { described_class.new(target: root, tools: tools, reporter: Aethorify::CLI::Reporter.new(io: io)) }

  let(:io) { StringIO.new }
  let(:tools) { instance_double(Aethorify::CLI::ToolRunner, run: true, quiet: ["--quiet"]) }
  let(:gemfile) { File.join(root, "Gemfile") }
  let(:install) { ["bundle", "install", "--quiet", { chdir: root }] }

  before do
    File.write(gemfile, %(source "https://rubygems.org"\ngem "rails"\ngem "reek"\n))
    File.write(File.join(root, "Gemfile.lock"), "GEM\n  specs:\n    rails (8.1.4)\n    reek (6.6.1)\n\nDEPENDENCIES\n")
  end

  describe "#call" do
    it "reports the step once" do
      setup.call
      expect(io.string.scan("         run  bundle install").size).to eq(1)
    end

    it "pins the gems init added to the minor Bundler resolved" do
      setup.call
      expect(File.read(gemfile)).to include(%(gem "reek", "~> 6.6"\n))
    end

    it "leaves the gems init did not add" do
      setup.call
      expect(File.read(gemfile)).to include(%(gem "rails"\n))
    end

    it "installs again to record the pins in the lockfile" do
      setup.call
      expect(tools).to have_received(:run).with(*install).twice
    end

    it "installs once when nothing needs a pin" do
      File.write(gemfile, %(gem "reek", "~> 6.6"\n))
      setup.call
      expect(tools).to have_received(:run).with(*install).once
    end

    it "fails when the gems cannot be installed" do
      allow(tools).to receive(:run).and_return(false)
      expect { setup.call }.to raise_error(described_class::Error, /bundle install failed/)
    end

    context "when freezing every gem of a new app" do
      subject(:setup) do
        described_class.new(target: root, tools: tools, reporter: Aethorify::CLI::Reporter.new(io: io), scope: :all)
      end

      before do
        allow(Aethorify::Support::ProcessRunner).to receive(:capture).and_return(ToolResult.ok(""))
        File.write(gemfile, <<~GEMFILE)
          gem "rails", "~> 8.1.4"
          gem "puma", ">= 5.0"
          gem "bootsnap", require: false
          gem "reek"
        GEMFILE
        File.write(File.join(root, "Gemfile.lock"), <<~LOCK)
          GEM
            specs:
              bootsnap (1.26.2)
              puma (8.2.0)
              rails (8.1.4)
              reek (6.6.1)

          DEPENDENCIES
        LOCK
        setup.call
      end

      it "pins the gems Rails wrote to the minor Bundler resolved" do
        expect(File.read(gemfile))
          .to include(%(gem "puma", "~> 8.2"\n), %(gem "bootsnap", "~> 1.26", require: false\n))
      end

      it "keeps a pin that already matches what Bundler resolved" do
        expect(File.read(gemfile)).to include(%(gem "rails", "~> 8.1.4"\n))
      end

      it "pins the gems init added too" do
        expect(File.read(gemfile)).to include(%(gem "reek", "~> 6.6"\n))
      end
    end

    context "when a newer release is outside a pin of a new app" do
      subject(:setup) do
        described_class.new(target: root, tools: tools, reporter: Aethorify::CLI::Reporter.new(io: io), scope: :all)
      end

      before do
        outdated = "rubocop (newest 2.0.0, installed 1.93.0, requested ~> 1.93)\n"
        allow(Aethorify::Support::ProcessRunner)
          .to receive(:capture)
          .with(*described_class::OUTDATED, chdir: root)
          .and_return(ToolResult.ok(outdated))
      end

      it "says which gem its pin holds back" do
        setup.call
        expect(io.string).to include("        warn  Held back by its pin: rubocop 2.0.0")
      end
    end

    it "does not look for newer releases in an existing app" do
      allow(Aethorify::Support::ProcessRunner).to receive(:capture)
      setup.call
      expect(Aethorify::Support::ProcessRunner).not_to have_received(:capture)
    end
  end
end
