# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::UpdateActions do
  describe "#call" do
    include TmpRoot

    subject(:command) do
      described_class.new(
        root: root,
        options: CommandOptionsHelper.command_options(mode: mode, verbosity: :verbose),
        io: io,
        latest: latest
      )
    end

    let(:mode) { :apply }
    let(:io) { StringIO.new }
    let(:workflow_path) { File.join(root, ".github", "workflows", "verify.yml") }

    let(:latest) do
      Aethorify::Capabilities::Automation::LefthookGithubActions::Actions::Latest.new(
        resolver: ->(action) { { "actions/checkout" => [[4, 2, 2], [4, 3, 0], [7, 0, 1], [7]] }[action] }
      )
    end

    before do
      FileUtils.mkdir_p(File.dirname(workflow_path))
      File.write(workflow_path, <<~YAML)
        jobs:
          verify:
            steps:
              - uses: actions/checkout@v4.2.2
      YAML
    end

    context "when applying" do
      before do
        command.call
      end

      it "moves dotted pins within their major" do
        expect(File.read(workflow_path)).to include("actions/checkout@v4.3.0")
      end

      it "reports the bump" do
        expect(io.string).to include("actions/checkout: v4.2.2 → v4.3.0")
      end

      it "reports completion" do
        expect(io.string).to include("          ok  Actions updated")
      end
    end

    context "when dry-run" do
      let(:mode) { :dry_run }

      before do
        command.call
      end

      it "does not write the workflow" do
        expect(File.read(workflow_path)).to include("actions/checkout@v4.2.2")
      end

      it "reports without writing" do
        expect(io.string).to include("          ok  Would update actions")
      end
    end

    context "with a floating pin" do
      before do
        File.write(workflow_path, "steps:\n  - uses: actions/checkout@v4\n")
      end

      it "leaves it alone" do
        command.call
        expect(File.read(workflow_path)).to include("actions/checkout@v4\n")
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
  end
end
