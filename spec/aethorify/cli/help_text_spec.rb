# frozen_string_literal: true

RSpec.describe Aethorify::CLI::HelpText do
  subject(:text) { described_class.new(Aethorify::CLI::App, terminal:, shell:).to_s }

  # A shell on a stream that is not a terminal, whatever terminal runs the suite: it shows no color.
  let(:shell) { Aethorify::CLI::ConsoleShell.new(stream) }
  let(:stream) { StringIO.new }
  let(:summary) { described_class::SUMMARY }
  let(:terminal) { AethorKit::Logo::Terminal.new(art: false, truecolor: false, columns: 120, cell_ratio: 2.0) }
  let(:plain_lines) { text.gsub(AethorKit::Style::ESCAPES, "").lines(chomp: true) }

  context "when the terminal shows no logo" do
    it "starts with the plain line with the version and the summary" do
      expect(text).to start_with("aethorify #{Aethorify::VERSION} — #{summary}\n\nUsage: aethorify COMMAND [OPTIONS]")
    end

    it "lists the applications commands, with help among them" do
      expect(text).to include("Applications:", "help", "Describe available commands or one specific command")
    end

    it "lists the global options last, with no footer" do
      expect(text).to end_with("Show a line for each file")
    end

    it "does not list the flags -h/--help and -v/--version" do
      expect(text).not_to include("--help", "--version")
    end
  end

  context "when the terminal shows the logo" do
    let(:terminal) { AethorKit::Logo::Terminal.new(art: true, truecolor: false, columns: 160, cell_ratio: 2.0) }

    it "puts the wordmark of aethorify and the version in one line beside the logo" do
      expect(plain_lines.first).to end_with("A E T H O R I F Y · #{Aethorify::VERSION}")
    end

    it "points to the site on the last row of the logo" do
      expect(plain_lines.grep(/More at https:\/\/aethorframework\.org\//).size).to eq(1)
    end

    it "puts the usage and the global options beside the logo on a wide terminal" do
      beside = plain_lines.grep(/\A\s+\S.*(Usage: aethorify|--dry-run|--verbose)/)
      expect(beside.size).to eq(3)
    end

    it "leaves the global options out of the sections when they sit beside the logo" do
      expect(plain_lines).not_to include("Global Options:")
    end

    it "does not repeat the summary" do
      expect(text).not_to include(summary)
    end

    context "when the output is a color terminal" do
      before do
        allow(stream).to receive(:tty?).and_return(true)
      end

      it "titles the sections in the accent color" do
        title = text.lines.find { |line| line.include?("Applications") }
        expect(title).to start_with(AethorKit::Style.escape(:accent))
      end
    end

    context "when the terminal is narrow" do
      let(:terminal) { AethorKit::Logo::Terminal.new(art: true, truecolor: false, columns: 60, cell_ratio: 2.0) }

      it "puts the usage under the logo" do
        expect(plain_lines).to include("Usage: aethorify COMMAND [OPTIONS]")
      end

      it "closes the sections with the global options" do
        expect(plain_lines).to include("Global Options:")
      end
    end
  end
end
