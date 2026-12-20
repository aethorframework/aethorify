# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::UpdateGems do
  include TmpRoot

  subject(:command) do
    described_class.new(root: root, options: CommandOptionsHelper.command_options(mode:, verbosity:), io: io)
  end

  let(:mode) { :apply }
  let(:verbosity) { :quiet }
  let(:io) { StringIO.new }

  describe "#call" do
    before do
      allow(Aethorify::Support::ProcessRunner).to receive(:capture).and_return(GemsFixture.successful_capture)
    end

    context "when Gemfile and lockfile are present" do
      before do
        GemsFixture.write(root)
      end

      it "reports the update" do
        command.call
        expect(io.string).to include("          ok  Gems updated")
      end

      it "keeps the Gemfile constraints" do
        command.call
        expect(File.read(File.join(root, "Gemfile"))).to include('gem "rails", "~> 7.1"')
      end

      it "runs bundle update within current constraints" do
        command.call
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:capture)
          .with("bundle", "update", chdir: File.expand_path(root))
      end
    end

    context "when dry-run" do
      let(:mode) { :dry_run }

      before do
        GemsFixture.write(root)
        command.call
      end

      it "reports without updating" do
        expect(io.string).to include("          ok  Would update gems")
      end

      it "does not run bundle update" do
        expect(Aethorify::Support::ProcessRunner).not_to have_received(:capture)
      end
    end

    context "when verbose" do
      let(:verbosity) { :verbose }

      before do
        GemsFixture.write(root)
        allow(Aethorify::Support::ProcessRunner).to receive(:stream).and_return(true)
      end

      it "streams bundle update" do
        command.call
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:stream)
          .with("bundle", "update", chdir: File.expand_path(root))
      end
    end

    context "when bundle update fails" do
      before do
        GemsFixture.write(root)
        allow(Aethorify::Support::ProcessRunner)
          .to receive(:capture)
          .and_return(GemsFixture.failed_capture(stderr: "failed\n"))
      end

      it "raises with the bundle stderr" do
        expect { command.call }.to raise_error(described_class::Error, "failed")
      end
    end

    context "when Gemfile is missing" do
      before do
        File.write(File.join(root, "Gemfile.lock"), GemsFixture.default_lockfile)
      end

      it "raises a ready error" do
        expect { command.call }.to raise_error(described_class::Error, "missing_gemfile")
      end
    end
  end
end
