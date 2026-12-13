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
end
