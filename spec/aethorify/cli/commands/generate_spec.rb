# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::Generate do
  include TmpRoot

  subject(:generate) { described_class.new(args: args, options: options, io: io, root: root) }

  let(:args) { %w[resource Group name:string --no-helper] }
  let(:options) { CommandOptionsHelper.command_options }
  let(:io) { StringIO.new }
  let(:changes) { instance_double(Aethorify::CLI::RubyChanges, snapshot: {}, autocorrect: true) }

  before do
    FileUtils.mkdir_p(File.join(root, "bin"))
    FileUtils.touch(File.join(root, "bin/rails"))
    allow(Aethorify::Support::ProcessRunner).to receive(:stream).and_return(true)
    allow(Aethorify::CLI::RubyChanges).to receive(:new).and_return(changes)
  end

  # The generators come with the gem: the app has it in its Gemfile.
  def install_generators
    File.write(File.join(root, "Gemfile"), %(source "https://rubygems.org"\ngem "aethorify", "~> 0.1"\n))
  end

  def attempt(command)
    command.call
  rescue described_class::Error
    nil
  end

  def rails_call(*arguments)
    [File.join(root, "bin/rails"), "generate", *arguments]
  end

  describe "#call" do
    it "passes any other generator straight to bin/rails" do
      described_class.new(args: %w[model Group name:string], io: io, root: root).call
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:stream)
        .with(*rails_call("model", "Group", "name:string"), chdir: root)
        .once
    end

    context "with the Aethor generators installed" do
      before { install_generators }

      it "runs Rails' scaffold with the attributes" do
        generate.call
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:stream)
          .with(*rails_call("scaffold", "Group", "name:string", "--no-helper", "--no-request-specs"), chdir: root)
      end

      it "then runs aethor:endpoint with the attributes and every action" do
        generate.call
        expect(Aethorify::Support::ProcessRunner).to have_received(:stream).with(
          *rails_call("aethor:endpoint", "Group", "name:string", "--actions", *Aethorify::CLI::Commands::Generate::Plan::CRUD, "--replace-controller"),
          chdir: root
        )
      end

      it "autocorrects what the generators wrote" do
        generate.call
        expect(changes).to have_received(:autocorrect).with({})
      end

      it "warns when RuboCop still reports offenses" do
        allow(changes).to receive(:autocorrect).and_return(false)
        generate.call
        expect(io.string).to include("warn   RuboCop still reports offenses")
      end

      it "runs aethor:page after Rails' controller for a page" do
        described_class.new(args: %w[page Health show], io: io, root: root).call
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:stream)
          .with(*rails_call("aethor:page", "Health", "show"), chdir: root)
      end

      it "turns a verb and a path into the action of aethor:endpoint" do
        described_class.new(args: %w[endpoint post orders], io: io, root: root).call
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:stream)
          .with(*rails_call("aethor:endpoint", "orders", "--collection", "--actions", "create"), chdir: root)
          .once
      end

      it "reports an invalid endpoint as an error" do
        expect { described_class.new(args: %w[endpoint delete orders], io: io, root: root).call }
          .to raise_error(described_class::Error, /no action for `delete orders`/)
      end
    end

    context "with a dry run" do
      subject(:generate) do
        described_class
          .new(args: args, options: CommandOptionsHelper.command_options(mode: :dry_run), io: io, root: root)
      end

      before do
        install_generators
      end

      it "runs the generators with --pretend" do
        generate.call
        expect(Aethorify::Support::ProcessRunner).to have_received(:stream).with(
          *rails_call("scaffold", "Group", "name:string", "--no-helper", "--no-request-specs", "--pretend"),
          chdir: root
        )
      end

      it "does not autocorrect" do
        generate.call
        expect(changes).not_to have_received(:autocorrect)
      end
    end

    context "without the Aethor generators" do
      before do
        File.write(File.join(root, "Gemfile"), %(source "https://rubygems.org"\ngem "rails"\n))
      end

      it "asks to run init" do
        expect { generate.call }.to raise_error(
          described_class::Error,
          /aethor:endpoint generator comes with the aethorify gem.*run aethorify init/,
        )
      end

      it "does not run Rails' scaffold" do
        attempt(generate)
        expect(Aethorify::Support::ProcessRunner).not_to have_received(:stream)
      end

      it "still runs the plain Rails generators" do
        described_class.new(args: %w[scaffold Group], io: io, root: root).call
        expect(Aethorify::Support::ProcessRunner)
          .to have_received(:stream)
          .with(*rails_call("scaffold", "Group"), chdir: root)
      end
    end

    context "without a generator" do
      let(:args) { [] }

      it "fails" do
        expect { generate.call }.to raise_error(described_class::Error, /missing generator/)
      end
    end

    context "when the directory is not a Rails app" do
      before { FileUtils.rm_f(File.join(root, "bin/rails")) }

      it "fails" do
        expect { generate.call }.to raise_error(described_class::Error, /not a Rails app/)
      end
    end

    context "when rails generate fails" do
      before do
        install_generators
        allow(Aethorify::Support::ProcessRunner).to receive(:stream).and_return(false)
      end

      it "fails and names the generator" do
        expect { generate.call }.to raise_error(described_class::Error, /rails generate scaffold failed/)
      end
    end
  end
end
