# frozen_string_literal: true

RSpec.describe Aethorify::CLI do
  def run_cli(*argv)
    CaptureStreams.call { described_class.run(argv) }
  end

  describe ".run" do
    it_behaves_like "a CLI command", argv: %w[gems update], command_class: Aethorify::CLI::Commands::UpdateGems
    it_behaves_like "a CLI command", argv: %w[gems upgrade], command_class: Aethorify::CLI::Commands::UpgradeGems
    it_behaves_like "a CLI command", argv: %w[actions update], command_class: Aethorify::CLI::Commands::UpdateActions
    it_behaves_like "a CLI command", argv: %w[actions upgrade], command_class: Aethorify::CLI::Commands::UpgradeActions
    it_behaves_like "a CLI command", argv: %w[init], command_class: Aethorify::CLI::Commands::Init

    %w[--version -v].each do |flag|
      context "with #{flag}" do
        it "prints the gem version" do
          expect(run_cli(flag)).to have_attributes(status: 0, stdout: "#{Aethorify::VERSION}\n")
        end
      end
    end

    context "with the old version command" do
      it "is no longer a command" do
        expect(run_cli("version")).to have_attributes(status: 1)
      end
    end

    context "with -v after a command" do
      let(:init) { instance_double(Aethorify::CLI::Commands::Init, call: nil) }

      before do
        allow(Aethorify::CLI::Commands::Init).to receive(:new).and_return(init)
      end

      it "means --verbose" do
        run_cli("init", "-v")
        expect(Aethorify::CLI::Commands::Init)
          .to have_received(:new).with(hash_including(options: an_object_having_attributes(verbose?: true)))
      end
    end

    context "with init --json" do
      let(:init) { instance_double(Aethorify::CLI::Commands::Init, call: nil) }

      before do
        allow(Aethorify::CLI::Commands::Init).to receive(:new).and_return(init)
      end

      it "reports the dry run as JSON" do
        run_cli("init", "--dry-run", "--json")
        expect(Aethorify::CLI::Commands::Init)
          .to have_received(:new).with(hash_including(options: an_object_having_attributes(json?: true)))
      end

      it "refuses to write and report JSON at once" do
        result = run_cli("init", "--json")
        expect(result).to have_attributes(status: 1, stderr: a_string_including("--json needs --dry-run"))
      end

      it "does not run init when it refuses" do
        run_cli("init", "--json")
        expect(init).not_to have_received(:call)
      end
    end

    %w[--help -h].each do |flag|
      context "with #{flag}" do
        let(:help_fragments) do
          [
            "Usage: aethorify COMMAND [OPTIONS]",
            "Applications:", "init", "new", "generate", "help",
            "Actions:", "actions update", "actions upgrade", "Gems:", "gems update", "gems upgrade",
            "Global Options:", "--dry-run", "-v, --verbose",
          ]
        end

        it "prints commands, domain commands and global options" do
          expect(run_cli(flag)).to have_attributes(status: 0, stdout: a_string_including(*help_fragments))
        end
      end
    end

    context "with no arguments" do
      it "prints the top-level help" do
        expect(run_cli).to have_attributes(stdout: a_string_including("Usage: aethorify COMMAND"))
      end
    end

    context "with init --force --alias" do
      let(:init) { instance_double(Aethorify::CLI::Commands::Init, call: nil) }
      let(:forced) { an_object_having_attributes(force?: true) }

      before do
        allow(Aethorify::CLI::Commands::Init).to receive(:new).and_return(init)
        allow(Dir).to receive(:pwd).and_return("/work/app")
      end

      it "passes force and the alias to Init" do
        run_cli("init", "--force", "--alias", "billing")
        expect(Aethorify::CLI::Commands::Init)
          .to have_received(:new)
          .with(hash_including(app_alias: "billing", root: "/work/app", options: forced))
      end

      it "gives Init the tools to install the gems" do
        run_cli("init", "--force", "--alias", "billing")
        expect(Aethorify::CLI::Commands::Init)
          .to have_received(:new)
          .with(hash_including(tools: an_instance_of(Aethorify::CLI::ToolRunner)))
      end

      it "returns success" do
        expect(run_cli("init", "--force", "--alias", "billing").status).to eq(0)
      end
    end

    context "with new" do
      let(:app) { instance_double(Aethorify::CLI::Commands::NewApp, call: nil) }

      before do
        allow(Aethorify::CLI::Commands::NewApp).to receive(:new).and_return(app)
      end

      it "returns success" do
        expect(run_cli("new", "billing").status).to eq(0)
      end

      it "creates the app" do
        run_cli("new", "billing")
        expect(Aethorify::CLI::Commands::NewApp)
          .to have_received(:new)
          .with(hash_including(name: "billing", rails_args: []))
      end

      it "runs the app creation" do
        run_cli("new", "billing")
        expect(app).to have_received(:call)
      end

      it "passes the options after -- to rails new" do
        run_cli("new", "billing", "--", "--skip-active-storage")
        expect(Aethorify::CLI::Commands::NewApp)
          .to have_received(:new)
          .with(hash_including(rails_args: %w[--skip-active-storage]))
      end

      it "reports a failure" do
        allow(app).to receive(:call).and_raise(Aethorify::CLI::Commands::NewApp::Error, "billing already exists")
        expect(run_cli("new", "billing"))
          .to have_attributes(status: 1, stderr: match(/error\s+billing already exists/))
      end

      it "shows its own help" do
        expect(run_cli("new", "--help")).to have_attributes(stdout: include('aethorify new NAME'))
      end
    end

    context "with generate" do
      let(:generate) { instance_double(Aethorify::CLI::Commands::Generate, call: nil) }
      let(:scaffold_args) { %w[scaffold Group name:string --no-helper --skip-routes] }

      before do
        allow(Aethorify::CLI::Commands::Generate).to receive(:new).and_return(generate)
      end

      %w[g generate].each do |name|
        it "returns success through `#{name}`" do
          expect(run_cli(name, *scaffold_args).status).to eq(0)
        end

        it "keeps the options for Rails through `#{name}`" do
          run_cli(name, *scaffold_args)
          expect(Aethorify::CLI::Commands::Generate).to have_received(:new).with(hash_including(args: scaffold_args))
        end

        it "runs the generator through `#{name}`" do
          run_cli(name, *scaffold_args)
          expect(generate).to have_received(:call)
        end
      end

      it "takes its own options before the generator" do
        run_cli("g", "--dry-run", "scaffold", "Group")
        expect(Aethorify::CLI::Commands::Generate)
          .to have_received(:new)
          .with(hash_including(args: %w[scaffold Group], options: an_object_having_attributes(dry_run?: true)))
      end

      it "leaves --help of a generator to Rails" do
        run_cli("g", "scaffold", "--help")
        expect(Aethorify::CLI::Commands::Generate)
          .to have_received(:new)
          .with(hash_including(args: %w[scaffold --help]))
      end

      it "reports a failure" do
        allow(generate)
          .to receive(:call)
          .and_raise(Aethorify::CLI::Commands::Generate::Error, "not a Rails app (missing bin/rails)")
        expect(run_cli("g", "scaffold", "Group"))
          .to have_attributes(status: 1, stderr: match(/error\s+not a Rails app/))
      end
    end

    context "with an unknown command" do
      it "fails" do
        expect(run_cli("bogus")).to have_attributes(status: 1, stderr: include('Could not find command "bogus"'))
      end
    end

    context "with an unknown option" do
      it "fails" do
        expect(run_cli("init", "--bogus")).to have_attributes(status: 1, stderr: include('Unknown switches'))
      end
    end

    context "when gems update raises" do
      before do
        allow(Aethorify::CLI::Commands::UpdateGems)
          .to receive(:new)
          .and_raise(Aethorify::CLI::Commands::UpdateGems::Error, "missing_gemfile")
      end

      it "prints the error and returns failure" do
        expect(run_cli("gems", "update")).to have_attributes(status: 1, stderr: match(/error\s+missing_gemfile/))
      end
    end

    context "when actions upgrade raises" do
      before do
        allow(Aethorify::CLI::Commands::UpgradeActions)
          .to receive(:new)
          .and_raise(Aethorify::CLI::Commands::UpgradeActions::Error, "missing_workflows")
      end

      it "prints the error and returns failure" do
        expect(run_cli("actions", "upgrade")).to have_attributes(status: 1, stderr: match(/error\s+missing_workflows/))
      end
    end
  end
end
