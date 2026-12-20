# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::UpgradeGems do
  it "inherits from UpdateGems" do
    expect(described_class).to be < Aethorify::CLI::Commands::UpdateGems
  end

  describe "#call" do
    include TmpRoot

    subject(:command) { described_class.new(root: root, options: CommandOptionsHelper.command_options(mode:), io: io) }

    let(:mode) { :apply }
    let(:io) { StringIO.new }
    let(:gemfile_path) { File.join(root, "Gemfile") }

    before do
      GemsFixture.write(root)
      allow(Aethorify::Support::ProcessRunner).to receive(:capture) do |_command, *args, **|
        if args.first == "outdated"
          GemsFixture.failed_capture(stdout: "")
        else
          GemsFixture.successful_capture
        end
      end
    end

    def capture_outdated
      have_received(:capture)
        .with("bundle", "outdated", "--parseable", "--only-explicit", chdir: File.expand_path(root))
    end

    def capture_update
      have_received(:capture).with("bundle", "update", chdir: File.expand_path(root))
    end

    context "when applying" do
      before do
        command.call
      end

      it "reports the upgrade" do
        expect(io.string).to include("          ok  Gems upgraded")
      end

      it "rewrites Gemfile pins" do
        expect(File.read(gemfile_path)).to include('gem "rails", "~> 8.0"').and include('gem "puma", "~> 6.6.0"')
      end

      it "checks bundle outdated" do
        expect(Aethorify::Support::ProcessRunner).to capture_outdated
      end

      it "runs bundle update" do
        expect(Aethorify::Support::ProcessRunner).to capture_update
      end
    end

    context "when dry-run" do
      let(:mode) { :dry_run }

      before do
        command.call
      end

      it "reports without upgrading" do
        expect(io.string).to include("          ok  Would upgrade gems")
      end

      it "does not write the Gemfile" do
        expect(File.read(gemfile_path)).to eq(GemsFixture.default_gemfile)
      end

      it "checks bundle outdated" do
        expect(Aethorify::Support::ProcessRunner).to capture_outdated
      end

      it "does not run bundle update" do
        expect(Aethorify::Support::ProcessRunner).not_to capture_update
      end
    end
  end
end
