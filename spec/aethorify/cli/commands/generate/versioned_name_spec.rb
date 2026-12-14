# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::Generate::VersionedName do
  it "puts the version in front of the name, wherever the name is" do
    expect(described_class.new("Health", "v1").in(%w[--no-helper Health show])).to eq(%w[--no-helper v1/Health show])
  end

  it "leaves a name that starts with a version" do
    expect(described_class.new("v2/Health", "v1").in(%w[v2/Health show])).to eq(%w[v2/Health show])
  end

  it "changes nothing without a name" do
    expect(described_class.new(nil, "v1").in(%w[--help])).to eq(%w[--help])
  end
end
