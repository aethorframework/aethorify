# frozen_string_literal: true

RSpec.describe Aethorify::GemSetup do
  include TmpRoot

  subject(:setup) { described_class.new(target: root, tools: tools, reporter: Aethorify::Reporter.new(io: io)) }

  let(:io) { StringIO.new }
  let(:tools) { instance_double(Aethorify::ToolRunner, run: true, quiet: ["--quiet"]) }
  let(:gemfile) { File.join(root, "Gemfile") }
  let(:install) { ["bundle", "install", "--quiet", { chdir: root }] }

  before do
    File.write(gemfile, %(source "https://rubygems.org"\ngem "rails"\ngem "reek"\n))
    File.write(File.join(root, "Gemfile.lock"), "GEM\n  specs:\n    rails (8.1.4)\n    reek (6.6.1)\n\nDEPENDENCIES\n")
  end

  describe "#call" do
    it "reports the step once" do
      setup.call
      expect(io.string.scan("run    bundle install").size).to eq(1)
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
  end
end
