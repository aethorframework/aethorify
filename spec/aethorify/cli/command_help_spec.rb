# frozen_string_literal: true

RSpec.describe Aethorify::CLI::CommandHelp do
  let(:cli) { Aethorify::CLI }

  def help_of(*argv)
    CaptureStreams.call { cli.run(argv) }.stdout
  end

  it "writes the usage, what the command does and its options for COMMAND help" do
    expect(help_of("init", "help"))
      .to start_with("Usage:  aethorify init\n\nAdd to the current Rails app the Aethor conventions")
  end

  it "lists the options of the command and the global ones" do
    expect(help_of("init", "help")).to include("Options:", "--alias NAME", "--dry-run", "--verbose")
  end

  it "writes the path of the group in the usage of its commands" do
    expect(help_of("actions", "update", "help")).to start_with("Usage:  aethorify actions update\n")
  end

  it "writes the usage of a group" do
    expect(help_of("gems", "help")).to start_with("Usage:  aethorify gems COMMAND [OPTIONS]\n\nGems:\n")
  end

  it "lists the commands of a group with what is typed" do
    expect(help_of("gems", "help").lines(chomp: true).last(2)).to eq([
      "  gems update   Update gems within the Gemfile constraints (bundle update)",
      "  gems upgrade  Upgrade gems to the latest stable versions, majors included",
    ])
  end

  it "gives the same page for COMMAND help, COMMAND --help and help COMMAND" do
    pages = [%w[new help], %w[new --help], %w[help new]].map { |argv| help_of(*argv) }
    expect(pages.uniq.size).to eq(1)
  end

  it "describes help with what it does" do
    expect(help_of("help", "help"))
      .to start_with("Usage:  aethorify help [COMMAND]\n\nList the commands, or describe")
  end

  it "lists the examples of help and no options" do
    expect(help_of("help", "help"))
      .to end_with("Examples:\n  aethorify help\n  aethorify help init\n  aethorify init help\n\n")
  end
end
