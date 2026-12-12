# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Ruby::Mise::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:context) { Aethorify::Apply::Context.new(root: root) }
  let(:gemfile) { File.join(root, "Gemfile") }

  before do
    File.write(gemfile, %(source "https://rubygems.org"\nruby "4.0.0"\ngem "rails"\n))
    File.write(File.join(root, "Dockerfile.dev"), "ARG RUBY_VERSION=4.0.0\nFROM ruby:$RUBY_VERSION\n")
  end

  describe "#apply" do
    before { adapter.apply }

    it "points the Gemfile at .ruby-version" do
      expect(File.read(gemfile)).to include(%(ruby file: ".ruby-version"))
    end

    it "writes mise.toml when the app has none" do
      expect(File).to exist(File.join(root, "mise.toml"))
    end

    it "makes it present" do
      expect(adapter.present?).to be(true)
    end
  end

  describe "#ready_error" do
    it "needs a Gemfile" do
      FileUtils.rm_f(gemfile)
      expect(adapter.ready_error).to eq(:missing_gemfile)
    end
  end
end
