# frozen_string_literal: true

RSpec.describe Aethorify::CLI::HelpRoute do
  def route(*argv)
    described_class.new(argv).to_a
  end

  it "leaves a command line without a help flag alone" do
    expect(route("gems", "update")).to eq(%w[gems update])
  end

  it "leaves a leading help flag to Thor" do
    expect(route("--help")).to eq(%w[--help])
  end

  it "routes COMMAND --help to the help command" do
    expect(route("init", "--help")).to eq(%w[help init])
  end

  it "routes GROUP COMMAND --help to the help command of the group" do
    expect(route("gems", "update", "-h")).to eq(%w[gems help update])
  end

  it "routes `g --help` to the help command" do
    expect(route("g", "--help")).to eq(%w[help g])
  end

  it "leaves `g GENERATOR --help` to Rails" do
    expect(route("g", "scaffold", "--help")).to eq(%w[g scaffold --help])
  end

  it "leaves `generate GENERATOR -h` to Rails" do
    expect(route("generate", "scaffold", "-h")).to eq(%w[generate scaffold -h])
  end

  context "with the commands of the CLI" do
    def route_cli(*argv)
      described_class.new(argv, cli: Aethorify::CLI::App).to_a
    end

    it "routes COMMAND help to the help of the command" do
      expect(route_cli("init", "help")).to eq(%w[help init])
    end

    it "routes the alias of a command" do
      expect(route_cli("g", "help")).to eq(%w[help g])
    end

    it "routes GROUP COMMAND help to the help command of the group" do
      expect(route_cli("actions", "update", "help")).to eq(%w[actions help update])
    end

    it "routes help GROUP COMMAND to the help command of the group" do
      expect(route_cli("help", "gems", "upgrade")).to eq(%w[gems help upgrade])
    end

    it "leaves help as an argument of a command that is not a command path" do
      expect(route_cli("g", "scaffold", "help")).to eq(%w[g scaffold help])
    end

    it "routes GROUP help to the help of the group" do
      expect(route_cli("gems", "help")).to eq(%w[help gems])
    end

    it "ignores an option between the command and help" do
      expect(route_cli("init", "--dry-run", "help")).to eq(%w[help init])
    end

    it "ignores an option after help" do
      expect(route_cli("init", "help", "--dry-run")).to eq(%w[help init])
    end

    it "ignores an option before the command" do
      expect(route_cli("--dry-run", "init", "help")).to eq(%w[help init])
    end

    it "ignores an option inside a group command line" do
      expect(route_cli("actions", "update", "--dry-run", "help")).to eq(%w[actions help update])
    end

    it "leaves `help` as the value of an option that takes one" do
      expect(route_cli("init", "--alias", "help")).to eq(%w[init --alias help])
    end

    it "leaves `help` as the value of the short form of that option" do
      expect(route_cli("init", "-a", "help", "--dry-run")).to eq(%w[init -a help --dry-run])
    end

    it "leaves `help` as the value of an option stacked with another short option" do
      expect(route_cli("init", "-va", "help")).to eq(%w[init -va help])
    end

    it "leaves `help` as the value of an option written with an equals sign" do
      expect(route_cli("init", "--alias=help", "help")).to eq(%w[help init])
    end

    it "routes help after stacked short options and the value of one" do
      expect(route_cli("init", "-va", "api", "help")).to eq(%w[help init])
    end

    it "ignores an option the command does not declare" do
      expect(route_cli("init", "--unknown", "help")).to eq(%w[help init])
    end

    it "takes the options of the command named after a leading help" do
      expect(route_cli("help", "init", "--alias", "api")).to eq(%w[help init])
    end

    it "takes the short options of the command named after a leading help" do
      expect(route_cli("help", "init", "-a", "api")).to eq(%w[help init])
    end

    context "with an option whose value Thor rejects" do
      let(:cli) do
        Class.new(Thor) do
          desc "serve", "Serves"
          method_option :count, type: :numeric
          def serve = nil
        end
      end

      it "leaves the command line to Thor instead of raising" do
        expect(described_class.new(%w[serve --count many help], cli: cli).to_a).to eq(%w[serve --count many help])
      end
    end

    it "leaves `help` after the first unknown option of a command that hands the rest to Rails" do
      expect(route_cli("g", "--unknown", "help")).to eq(%w[g --unknown help])
    end

    it "still routes `help` written before that option" do
      expect(route_cli("g", "help", "--unknown")).to eq(%w[help g])
    end

    it "leaves `help` after the `--` terminator to the command" do
      expect(route_cli("new", "--", "help")).to eq(%w[new -- help])
    end

    it "routes help written before the `--` terminator" do
      expect(route_cli("init", "help", "--", "other")).to eq(%w[help init])
    end

    it "routes help after an option and its value" do
      expect(route_cli("init", "--alias", "api", "help")).to eq(%w[help init])
    end

    it "treats a flag that takes no value as an option only" do
      expect(route_cli("init", "--force", "help")).to eq(%w[help init])
    end

    it "ignores an option after help of a group command" do
      expect(route_cli("help", "gems", "--dry-run", "upgrade")).to eq(%w[gems help upgrade])
    end
  end
end
