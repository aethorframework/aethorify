# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/request_spec_text"

RSpec.describe Aethorify::Generators::Endpoint::RequestSpecText do
  subject(:text) { described_class.new(source) }

  let(:source) do
    %(RSpec.describe "x" do\n  media_type = "a"\n\n  path "/x" do\n    get("a") do\n    end\n  end\nend\n)
  end

  it "knows the local variables it declares" do
    expect(text.declares?("media_type")).to be(true)
  end

  it "knows the ones it does not" do
    expect(text.declares?("errors_schema")).to be(false)
  end

  it "adds schemas before the first path" do
    expect(text.add_schemas("  other = 1\n").to_s).to include("  other = 1\n  path \"/x\"")
  end

  it "does not change the text it was given" do
    expect { text.add_schemas("  other = 1\n") }.not_to(change(text, :to_s))
  end

  it "adds the operations whose verb the path lacks" do
    expect(text.add_operations("/x", { "get" => "G\n", "post" => "P\n" }, "BLOCK").to_s).to include("P\n")
  end

  it "does not repeat an operation of the path" do
    expect(text.add_operations("/x", { "get" => "G\n" }, "BLOCK").to_s).not_to include("G\n")
  end

  it "adds the whole block of a path that is missing" do
    expect(text.add_operations("/y", {}, "BLOCK\n").to_s).to end_with("\nBLOCK\nend\n")
  end

  it "leaves a path without a closing end as it is" do
    broken = %(RSpec.describe "x" do\n  path "/x" do\nend\n)
    expect(described_class.new(broken).add_operations("/x", { "get" => "G\n" }, "").to_s).to eq(broken)
  end

  it "fails when the spec has no closing end" do
    expect { described_class.new("x\n").add_schemas("y") }.to raise_error(ArgumentError, /no closing/)
  end
end
