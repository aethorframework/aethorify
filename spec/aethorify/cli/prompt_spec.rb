# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Prompt do
  def terminal(text)
    StringIO.new(text).tap { |io| allow(io).to receive(:tty?).and_return(true) }
  end

  def confirm(input, **options)
    described_class.new(input: input, output: StringIO.new, **options).confirm?("Install?")
  end

  describe "#confirm?" do
    it "answers yes without asking when assume_yes is set" do
      expect(confirm(StringIO.new, answers: :yes)).to be(true)
    end

    it "answers no when the input is not a terminal" do
      expect(confirm(StringIO.new("y\n"))).to be(false)
    end

    it "accepts an empty answer" do
      expect(confirm(terminal("\n"))).to be(true)
    end

    it "accepts yes" do
      expect(confirm(terminal("Yes\n"))).to be(true)
    end

    it "rejects any other answer" do
      expect(confirm(terminal("n\n"))).to be(false)
    end
  end
end
