# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Reporter do
  subject(:reporter) { described_class.new(io: io) }

  let(:io) { StringIO.new }

  context "when the output is not a terminal" do
    it "right-aligns the status word in a column of twelve, as plain text" do
      reporter.ok("done")
      expect(io.string).to eq("          ok  done\n")
    end

    it "prints every status as plain text" do
      reporter.run("one")
      reporter.warn("two")
      reporter.error("three")
      expect(io.string).to eq("         run  one\n        warn  two\n       error  three\n")
    end
  end

  context "when the output is a color terminal" do
    before do
      allow(io).to receive(:tty?).and_return(true)
    end

    it "paints the status word in the palette of the brand and not the message" do
      reporter.ok("done")
      expect(io.string).to eq("#{AethorKit::Style.escape(:ok)}\e[1m          ok#{AethorKit::Style::RESET}  done\n")
    end

    it "paints the errors in the error color" do
      reporter.error("bad")
      expect(io.string).to start_with(AethorKit::Style.escape(:error))
    end

    it "prints plain text with NO_COLOR" do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("NO_COLOR").and_return("1")
      reporter.ok("done")
      expect(io.string).to eq("          ok  done\n")
    end
  end
end
