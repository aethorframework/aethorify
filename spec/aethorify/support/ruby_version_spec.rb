# frozen_string_literal: true

RSpec.describe Aethorify::Support::RubyVersion do
  describe ".read" do
    it "returns the version pinned in .ruby-version" do
      expect(described_class.read).to eq(File.read(File.expand_path("../../../.ruby-version", __dir__)).strip)
    end

    it "looks like a Ruby version" do
      expect(described_class.read).to match(/\A\d+\.\d+\.\d+\z/)
    end
  end
end
