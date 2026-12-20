# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::NewApp do
  include TmpRoot

  subject(:app) { build_app }

  let(:io) { StringIO.new }
  let(:rails) { instance_double(Aethorify::CLI::RailsCli, installed?: true, unsupported: [], new_app: true) }
  let(:prompt) { instance_double(Aethorify::CLI::Prompt, confirm?: true) }

  def build_app(name: "billing", rails_args: [], **settings)
    described_class.new(
      name: name,
      rails_args: rails_args,
      options: CommandOptionsHelper.command_options(**settings),
      io: io,
      tools: { rails: rails, prompt: prompt }
    )
  end

  # Runs the app and swallows the failure an example is about to inspect through its side effects.
  def attempt
    app.call
  rescue described_class::Error, Aethorify::CLI::GemSetup::Error
    nil
  end

  def init
    @init ||= instance_double(Aethorify::CLI::Commands::Init, call: nil)
  end

  def actions
    @actions ||= instance_double(Aethorify::CLI::Commands::UpgradeActions, call: nil)
  end

  def target
    File.join(root, "billing")
  end

  def stub_install_result(result)
    allow(Aethorify::Support::ProcessRunner)
      .to receive(:capture)
      .with(*Aethorify::CLI::RailsCli::INSTALL, chdir: nil)
      .and_return(result)
  end

  before do
    allow(Dir).to receive(:pwd).and_return(root)
    allow(Aethorify::CLI::Commands::Init).to receive(:new).and_return(init)
    allow(Aethorify::CLI::Commands::UpgradeActions).to receive(:new).and_return(actions)
    allow(Aethorify::Support::ProcessRunner).to receive_messages(capture: ToolResult.ok, stream: true)
  end

  describe "#call" do
    it "runs rails new with the microservice flags" do
      app.call
      expect(rails)
        .to have_received(:new_app)
        .with("billing", [*described_class::RAILS_FLAGS, "--quiet"], chdir: root)
    end

    it "runs init in the new app" do
      app.call
      expect(Aethorify::CLI::Commands::Init).to have_received(:new).with(hash_including(root: target))
    end

    it "upgrades every action of the new app, the ones Rails wrote included" do
      app.call
      expect(Aethorify::CLI::Commands::UpgradeActions).to have_received(:new).with(hash_including(root: target))
    end

    it "warns and goes on when the actions cannot be upgraded" do
      allow(actions).to receive(:call).and_raise(Aethorify::CLI::Commands::UpgradeActions::Error, "missing_workflows")
      app.call
      expect(io.string)
        .to include("        warn  Actions not upgraded: missing_workflows", "          ok  Created billing")
    end

    it "runs bundle install" do
      app.call
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:capture)
        .with("bundle", "install", "--quiet", chdir: target)
    end

    it "installs lefthook" do
      app.call
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:capture)
        .with(*Aethorify::CLI::AppSetup::LEFTHOOK, chdir: target)
    end

    it "runs RuboCop" do
      app.call
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:capture)
        .with(*Aethorify::CLI::AppSetup::RUBOCOP, chdir: target)
    end

    it "keeps the output to one line per step" do
      app.call
      expect(io.string.lines.map { |line| line.strip[/\A\w+/] })
        .to all(satisfy { |status| %w[run ok].include?(status) })
    end

    it "reports the created app" do
      app.call
      expect(io.string).to include("          ok  Created billing")
    end

    it "keeps Active Storage and drops what a service does not own" do
      expect(described_class::RAILS_FLAGS)
        .to include("--api", "--database=postgresql", "--skip-kamal", "--skip-thruster", "--skip-solid")
    end

    it "does not skip Active Storage by default" do
      expect(described_class::RAILS_FLAGS).not_to include("--skip-active-storage")
    end

    context "with extra Rails options" do
      subject(:app) { build_app(rails_args: %w[--skip-active-storage]) }

      it "passes them after the defaults" do
        app.call
        expect(rails)
          .to have_received(:new_app)
          .with("billing", [*described_class::RAILS_FLAGS, "--quiet", "--skip-active-storage"], chdir: anything)
      end
    end

    context "with verbose output" do
      subject(:app) { build_app(verbosity: :verbose) }

      it "drops the quiet flag for rails new" do
        app.call
        expect(rails).to have_received(:new_app).with("billing", described_class::RAILS_FLAGS, chdir: root)
      end

      it "streams bundle install" do
        app.call
        expect(Aethorify::Support::ProcessRunner).to have_received(:stream).with("bundle", "install", chdir: target)
      end

      it "streams lefthook" do
        app.call
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:stream)
          .with(*Aethorify::CLI::AppSetup::LEFTHOOK, chdir: target)
      end
    end

    context "when init reports something" do
      before do
        allow(Aethorify::CLI::Commands::Init).to receive(:new) do |**kwargs|
          kwargs[:io].puts("         run  Standardizing scaffold")
          kwargs[:io].puts("        warn  Hardcoded Ruby pin in Dockerfile")
          kwargs[:io].puts("        warn  Run: bundle exec lefthook install -f")
          kwargs[:io].puts("          ok  Init complete for billing (workspace acme)")
          init
        end
      end

      it "relays warnings" do
        app.call
        expect(io.string).to include("        warn  Hardcoded Ruby pin in Dockerfile")
      end

      it "drops the progress lines" do
        app.call
        expect(io.string).not_to include("Standardizing scaffold", "Init complete")
      end

      it "drops the lefthook hint" do
        app.call
        expect(io.string).not_to include("lefthook install")
      end

      it "relays every line when verbose" do
        build_app(verbosity: :verbose).call
        expect(io.string).to include("Standardizing scaffold", "Init complete")
      end

      it "drops the lefthook hint when verbose" do
        build_app(verbosity: :verbose).call
        expect(io.string).not_to include("lefthook install")
      end
    end

    context "when the name is not a valid alias" do
      subject(:app) { build_app(name: "my_app") }

      it "fails" do
        expect { app.call }.to raise_error(described_class::Error, /invalid app name "my_app"/)
      end

      it "does not create anything" do
        attempt
        expect(rails).not_to have_received(:new_app)
      end
    end

    context "when the directory already exists" do
      before do
        FileUtils.mkdir_p(target)
      end

      it "fails" do
        expect { app.call }.to raise_error(described_class::Error, /billing already exists/)
      end
    end

    context "when this Rails does not know a flag" do
      before do
        allow(rails).to receive(:unsupported).and_return(%w[--skip-solid])
      end

      it "fails and names the flag" do
        expect { app.call }.to raise_error(described_class::Error, /does not support: --skip-solid/)
      end

      it "does not run rails new" do
        attempt
        expect(rails).not_to have_received(:new_app)
      end
    end

    context "when rails new fails" do
      before do
        allow(rails).to receive(:new_app).and_return(false)
      end

      it "fails" do
        expect { app.call }.to raise_error(described_class::Error, /rails new failed/)
      end

      it "stops before init" do
        attempt
        expect(Aethorify::CLI::Commands::Init).not_to have_received(:new)
      end
    end

    context "when bundle install fails" do
      before do
        allow(Aethorify::Support::ProcessRunner)
          .to receive(:capture)
          .with("bundle", "install", "--quiet", chdir: anything)
          .and_return(ToolResult.failed("Could not find gem foo"))
      end

      it "fails" do
        expect { app.call }.to raise_error(Aethorify::CLI::GemSetup::Error, /bundle install failed/)
      end

      it "prints what the tool reported" do
        attempt
        expect(io.string).to include("Could not find gem foo")
      end
    end

    context "when lefthook or RuboCop fail" do
      before do
        [Aethorify::CLI::AppSetup::LEFTHOOK, Aethorify::CLI::AppSetup::RUBOCOP].each do |command|
          allow(Aethorify::Support::ProcessRunner)
            .to receive(:capture).with(*command, chdir: anything)
            .and_return(ToolResult.failed)
        end
        app.call
      end

      it "warns once about lefthook" do
        expect(io.string.scan("        warn  Run: bundle exec lefthook install -f").size).to eq(1)
      end

      it "warns about RuboCop" do
        expect(io.string).to include("        warn  RuboCop still reports offenses")
      end

      it "still succeeds" do
        expect(io.string).to include("          ok  Created billing")
      end
    end

    context "when Rails is not installed" do
      before { allow(rails).to receive(:installed?).and_return(false) }

      it "installs it after confirmation" do
        app.call
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:capture)
          .with(*Aethorify::CLI::RailsCli::INSTALL, chdir: nil)
      end

      it "keeps the install output" do
        app.call
        expect(io.string).to include("         run  gem install rails")
      end

      it "stops when the user declines" do
        allow(prompt).to receive(:confirm?).and_return(false)
        expect { app.call }.to raise_error(described_class::Error, /Rails ~> 8\.0 is not installed/)
      end

      it "does not install when the user declines" do
        allow(prompt).to receive(:confirm?).and_return(false)
        attempt
        expect(Aethorify::Support::ProcessRunner)
          .not_to have_received(:capture)
          .with(*Aethorify::CLI::RailsCli::INSTALL, anything)
      end

      it "fails when the install fails" do
        stub_install_result(ToolResult.failed("ERROR: Could not find a valid gem"))
        expect { app.call }.to raise_error(described_class::Error, /gem install rails failed/)
      end

      it "prints what gem reported when the install fails" do
        stub_install_result(ToolResult.failed("ERROR: Could not find a valid gem"))
        attempt
        expect(io.string).to include("ERROR: Could not find a valid gem")
      end
    end

    context "when dry-run" do
      subject(:app) { build_app(mode: :dry_run) }

      before do
        app.call
      end

      it "prints the plan" do
        expect(io.string)
          .to include("Would run: rails new billing --api --database=postgresql", "Would run: aethorify init")
      end

      it "does not run rails new" do
        expect(rails).not_to have_received(:new_app)
      end

      it "does not run init" do
        expect(Aethorify::CLI::Commands::Init).not_to have_received(:new)
      end
    end
  end
end
