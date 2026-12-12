# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Spinner do
  subject(:spinner) { described_class.new(io) }

  let(:io) { StringIO.new }

  context "when the output is not a terminal" do
    it "draws nothing" do
      spinner.tick
      spinner.finish
      expect(io.string).to be_empty
    end
  end

  context "when the output is a terminal" do
    before { allow(io).to receive(:tty?).and_return(true) }

    it "draws a frame with the seconds elapsed" do
      spinner.tick
      expect(io.string).to include("#{described_class::FRAMES.first} 0s")
    end

    it "draws the next frame on each tick" do
      2.times { spinner.tick }
      expect(io.string).to include(described_class::FRAMES[1])
    end

    it "erases what it drew" do
      spinner.tick
      spinner.finish
      expect(io.string).to end_with(described_class::CLEAR)
    end

    it "erases nothing when it drew nothing" do
      spinner.finish
      expect(io.string).to be_empty
    end
  end
end
