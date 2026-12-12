# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::GemsApply do
  include TmpRoot

  subject(:apply) { described_class.new(context, mode: mode, output: output) }

  let(:mode) { :conservative }
  let(:output) { :silent }
  let(:context) { Aethorify::Standardize::ApplyContext.new(root: root, mode: :apply) }

  def gemfile_path
    File.join(root, "Gemfile")
  end

  def result
    @result ||= apply.apply
  end

  describe "#ready_error" do
    context "when Gemfile is missing" do
      before do
        File.write(File.join(root, "Gemfile.lock"), GemsFixture.default_lockfile)
      end

      it "returns missing_gemfile" do
        expect(apply.ready_error).to eq(:missing_gemfile)
      end
    end

    context "when Gemfile.lock is missing" do
      before do
        File.write(gemfile_path, GemsFixture.default_gemfile)
      end

      it "returns missing_lockfile" do
        expect(apply.ready_error).to eq(:missing_lockfile)
      end
    end

    context "when both files exist" do
      before do
        GemsFixture.write(root)
      end

      it "returns nil" do
        expect(apply.ready_error).to be_nil
      end
    end
  end

  describe "#apply" do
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

    context "when mode is conservative" do
      before do
        result
      end

      it "does not rewrite the Gemfile" do
        expect(File.read(gemfile_path)).to eq(GemsFixture.default_gemfile)
      end

      it "reports bundle success" do
        expect(result.bundle_success).to be(true)
      end

      it "runs bundle update" do
        expect(Aethorify::Support::ProcessRunner).to have_received(:capture).with("bundle", "update", chdir: root)
      end
    end

    context "when mode is upgrade" do
      let(:mode) { :upgrade }

      before do
        result
      end

      it "rewrites Gemfile pins" do
        expect(File.read(gemfile_path))
          .to include('gem "rails", "~> 8.0"')
          .and include('gem "puma", "~> 6.6.0"')
      end

      it "reports the Gemfile as changed" do
        expect(result.report.changed.map(&:relative_path)).to eq(["Gemfile"])
      end

      it "checks bundle outdated" do
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:capture)
          .with("bundle", "outdated", "--parseable", "--only-explicit", chdir: root)
      end

      it "runs bundle update" do
        expect(Aethorify::Support::ProcessRunner).to have_received(:capture).with("bundle", "update", chdir: root)
      end
    end

    context "when bundle outdated reports a major" do
      let(:mode) { :upgrade }

      before do
        GemsFixture.write(
          root,
          gemfile: <<~GEMFILE,
            source "https://rubygems.org"
            gem "auth0", "~> 5.18"
          GEMFILE
          lockfile: <<~LOCK
            GEM
              remote: https://rubygems.org/
              specs:
                auth0 (5.20.0)

            PLATFORMS
              ruby

            DEPENDENCIES
              auth0
          LOCK
        )
        allow(Aethorify::Support::ProcessRunner).to receive(:capture) do |_command, *args, **|
          if args.first == "outdated"
            GemsFixture.failed_capture(stdout: "auth0 (newest 6.1.0, installed 5.20.0, requested ~> 5.18)\n")
          else
            GemsFixture.successful_capture
          end
        end
      end

      it "rewrites the pin to the newest major" do
        apply.apply
        expect(File.read(gemfile_path)).to include('gem "auth0", "~> 6.1"')
      end
    end

    context "when dry-run" do
      let(:mode) { :upgrade }
      let(:context) { Aethorify::Standardize::ApplyContext.new(root: root, mode: :dry_run) }

      before do
        result
      end

      it "does not write the Gemfile" do
        expect(File.read(gemfile_path)).to eq(GemsFixture.default_gemfile)
      end

      it "reports Gemfile changes" do
        expect(result.report.changed.map(&:relative_path)).to eq(["Gemfile"])
      end

      it "checks bundle outdated" do
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:capture)
          .with("bundle", "outdated", "--parseable", "--only-explicit", chdir: root)
      end

      it "does not run bundle update" do
        expect(Aethorify::Support::ProcessRunner).not_to have_received(:capture).with("bundle", "update", chdir: root)
      end
    end

    context "when output is stream" do
      let(:output) { :stream }

      before do
        allow(Aethorify::Support::ProcessRunner).to receive(:stream).and_return(true)
      end

      it "reports bundle success" do
        expect(result.bundle_success).to be(true)
      end

      it "streams bundle update" do
        result
        expect(Aethorify::Support::ProcessRunner).to have_received(:stream).with("bundle", "update", chdir: root)
      end
    end

    context "when bundle update fails" do
      before do
        allow(Aethorify::Support::ProcessRunner).to receive(:capture) do |_command, *args, **|
          if args.first == "outdated"
            GemsFixture.failed_capture(stdout: "")
          else
            GemsFixture.failed_capture(stderr: "bundle failed\n")
          end
        end
      end

      it "reports bundle failure" do
        expect(result.bundle_success).to be(false)
      end

      it "returns the bundle error" do
        expect(result.bundle_error).to eq("bundle failed\n")
      end
    end
  end
end
