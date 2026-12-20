# frozen_string_literal: true

RSpec.describe Aethorify::CLI::AppSetup do
  subject(:setup) { described_class.new(target: "/work/app", tools: tools, reporter: reporter) }

  let(:io) { StringIO.new }
  let(:reporter) { Aethorify::CLI::Reporter.new(io: io) }
  let(:tools) { instance_double(Aethorify::CLI::ToolRunner, run: true, quiet: ["--quiet"]) }
  let(:gems) { instance_double(Aethorify::CLI::GemSetup, call: nil) }

  before do
    allow(Aethorify::CLI::GemSetup).to receive(:new).and_return(gems)
  end

  describe "#call" do
    it "installs and pins the gems in the app" do
      setup.call
      expect(Aethorify::CLI::GemSetup)
        .to have_received(:new)
        .with(target: "/work/app", tools: tools, reporter: reporter, scope: :all)
    end

    it "installs the gems before anything else runs" do
      allow(gems).to receive(:call).and_raise(Aethorify::CLI::GemSetup::Error, "bundle install failed")
      expect { setup.call }.to raise_error(Aethorify::CLI::GemSetup::Error)
    end

    it "installs the git hooks in the app" do
      setup.call
      expect(tools).to have_received(:run).with(*described_class::LEFTHOOK, chdir: "/work/app")
    end

    it "corrects the code in the app" do
      setup.call
      expect(tools).to have_received(:run).with(*described_class::RUBOCOP, chdir: "/work/app")
    end

    it "reports the RuboCop pass" do
      setup.call
      expect(io.string).to include("         run  rubocop --autocorrect-all")
    end

    context "when lefthook and RuboCop fail" do
      before do
        allow(tools).to receive(:run).with(*described_class::LEFTHOOK, any_args).and_return(false)
        allow(tools).to receive(:run).with(*described_class::RUBOCOP, any_args).and_return(false)
        setup.call
      end

      it "warns once about lefthook" do
        expect(io.string.scan("        warn  Run: bundle exec lefthook install -f").size).to eq(1)
      end

      it "warns once about RuboCop" do
        expect(io.string.scan("        warn  RuboCop still reports offenses").size).to eq(1)
      end
    end
  end
end
