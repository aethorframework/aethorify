# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::Generate::ApiVersionFlag do
  def flag(*args)
    described_class.new(args)
  end

  it "reads the version after the flag" do
    expect(flag("Order", "--api-version", "v2", "-o").version).to eq("v2")
  end

  it "takes the flag and its value out of the arguments" do
    expect(flag("Order", "--api-version", "v2", "-o").rest).to eq(%w[Order -o])
  end

  it "reads the version written with an equals sign" do
    expect(flag("Order", "--api-version=v3").version).to eq("v3")
  end

  it "takes out a flag written with an equals sign" do
    expect(flag("Order", "--api-version=v3", "-o").rest).to eq(%w[Order -o])
  end

  it "has no version without the flag" do
    expect(flag("Order", "-o").version).to be_nil
  end

  it "keeps the arguments without the flag" do
    expect(flag("Order", "-o").rest).to eq(%w[Order -o])
  end
end
