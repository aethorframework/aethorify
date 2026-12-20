# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::UpgradeActions do
  describe "#call" do
    include TmpRoot

    subject(:command) do
      described_class.new(
        root: root,
        options: CommandOptionsHelper.command_options(mode:, verbosity: :verbose),
        io: io,
        latest: latest
      )
    end

    let(:mode) { :apply }
    let(:io) { StringIO.new }
    let(:workflow_path) { File.join(root, ".github", "workflows", "image.yml") }

    let(:latest) do
      Aethorify::Capabilities::Automation::LefthookGithubActions::Actions::Latest.new(
        resolver: lambda { |action|
          {
            "docker/setup-buildx-action" => [[4, 0, 0], [4]],
            "actions/checkout" => [[4, 3, 0], [7, 0, 1], [7]]
          }[action]
        }
      )
    end

    before do
      FileUtils.mkdir_p(File.dirname(workflow_path))
      File.write(workflow_path, <<~YAML)
        on: pull_request
        jobs:
          image:
            steps:
              - uses: actions/checkout@v4
              - uses: docker/setup-buildx-action@v3
      YAML
    end

    context "when applying" do
      before do
        command.call
      end

      it "rewrites the checkout major" do
        expect(File.read(workflow_path)).to include("actions/checkout@v7")
      end

      it "rewrites the setup-buildx major" do
        expect(File.read(workflow_path)).to include("docker/setup-buildx-action@v4")
      end

      it "reports completion" do
        expect(io.string).to include("          ok  Actions upgraded")
      end
    end

    context "when dry-run" do
      let(:mode) { :dry_run }

      before do
        command.call
      end

      it "does not write the workflow" do
        expect(File.read(workflow_path)).to include("actions/checkout@v4\n")
      end

      it "reports the bump" do
        expect(io.string).to include("actions/checkout: v4 → v7")
      end

      it "reports completion" do
        expect(io.string).to include("          ok  Would upgrade actions")
      end
    end

    context "when workflows directory is missing" do
      before do
        FileUtils.rm_rf(File.join(root, ".github"))
      end

      it "raises a ready error" do
        expect { command.call }.to raise_error(described_class::Error, /missing_workflows/)
      end
    end

    context "with a soft-skipped breaking major" do
      before do
        File.write(workflow_path, <<~YAML)
          on: pull_request_target
          jobs:
            image:
              steps:
                - uses: actions/checkout@v4
        YAML
        command.call
      end

      it "leaves the pin" do
        expect(File.read(workflow_path)).to include("actions/checkout@v4")
      end

      it "warns" do
        expect(io.string).to match(/warn\s+actions\/checkout:/)
      end
    end
  end
end
