# frozen_string_literal: true

RSpec.describe Aethorify::AppSetup do
  subject(:setup) { described_class.new(target: "/work/app", tools: tools, reporter: reporter) }

  let(:io) { StringIO.new }
  let(:reporter) { Aethorify::Reporter.new(io: io) }
  let(:tools) { instance_double(Aethorify::ToolRunner, run: true, quiet: ["--quiet"]) }

  describe "#call" do
    it "installs the gems in the app" do
      setup.call
      expect(tools).to have_received(:run).with("bundle", "install", "--quiet", chdir: "/work/app")
    end

    it "installs the git hooks in the app" do
      setup.call
      expect(tools).to have_received(:run).with(*described_class::LEFTHOOK, chdir: "/work/app")
    end

    it "corrects the code in the app" do
      setup.call
      expect(tools).to have_received(:run).with(*described_class::RUBOCOP, chdir: "/work/app")
    end

    it "reports the commands it runs" do
      setup.call
      expect(io.string).to include("run    bundle install", "run    rubocop --autocorrect-all")
    end

    it "fails when the gems cannot be installed" do
      allow(tools).to receive(:run).with("bundle", "install", any_args).and_return(false)
      expect { setup.call }.to raise_error(described_class::Error, /bundle install failed/)
    end

    context "when lefthook and RuboCop fail" do
      before do
        allow(tools).to receive(:run).with(*described_class::LEFTHOOK, any_args).and_return(false)
        allow(tools).to receive(:run).with(*described_class::RUBOCOP, any_args).and_return(false)
        setup.call
      end

      it "warns once about lefthook" do
        expect(io.string.scan("warn   Run: bundle exec lefthook install -f").size).to eq(1)
      end

      it "warns once about RuboCop" do
        expect(io.string.scan("warn   RuboCop still reports offenses").size).to eq(1)
      end
    end
  end
end
