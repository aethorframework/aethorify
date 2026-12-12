# frozen_string_literal: true

RSpec.describe Aethorify::CLI::SupportedRails do
  include TmpRoot

  subject(:check) { described_class.new(root) }

  def lock_railties(version)
    File.write(
      File.join(root, "Gemfile.lock"), "GEM\n  remote: https://rubygems.org/\n  specs:\n    railties (#{version})\n\n"
    )
  end

  describe "#problem" do
    it "is nil for a Rails inside the supported range" do
      lock_railties("8.1.4.1")
      expect(check.problem).to be_nil
    end

    it "explains a Rails above the range" do
      lock_railties("9.0.0")
      expect(check.problem).to eq(
        "Rails 9.0.0 is not supported: aethorify #{Aethorify::VERSION} needs Rails #{Aethorify::CLI::RailsCli::REQUIREMENT}"
      )
    end

    it "explains a Rails below the range" do
      lock_railties("7.2.2")
      expect(check.problem).to start_with("Rails 7.2.2 is not supported")
    end

    it "is nil without a Gemfile.lock" do
      expect(check.problem).to be_nil
    end

    it "is nil when the lockfile has no railties" do
      File.write(File.join(root, "Gemfile.lock"), "GEM\n  specs:\n    rack (3.1.0)\n\n")
      expect(check.problem).to be_nil
    end
  end
end
