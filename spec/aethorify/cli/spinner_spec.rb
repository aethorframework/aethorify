# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Spinner do
  subject(:spinner) { described_class.new(io) }

  let(:io) { StringIO.new }
  let(:glyph) { AethorKit::Spinner::Bolt::GLYPH }

  context "when the output is not a terminal" do
    it "draws nothing" do
      spinner.tick
      spinner.finish
      expect(io.string).to be_empty
    end
  end

  context "when the output is a terminal" do
    before { allow(io).to receive(:tty?).and_return(true) }

    it "draws the bolt with the seconds elapsed" do
      spinner.tick
      expect(io.string.gsub(/\e\[[0-9;]*m/, "")).to include("#{glyph} 0s")
    end

    it "draws the bolt in the next shade of the flicker on each tick" do
      allow(AethorKit::Style).to receive(:color?).and_return(true)
      2.times { spinner.tick }
      shades = io.string.split(glyph).first(2).map { |part| part[/\e\[[0-9;]+m\z/] }
      expect(shades.uniq.size).to eq(2)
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
