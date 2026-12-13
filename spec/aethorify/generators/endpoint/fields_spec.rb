# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/fields"

RSpec.describe Aethorify::Generators::Endpoint::Fields do
  subject(:fields) { described_class.new([total, group]) }

  let(:attribute) { Struct.new(:column_name, :name, :type, :reference?, keyword_init: true) }
  let(:total) { attribute.new(column_name: "total_cents", name: "total_cents", type: :integer, reference?: false) }
  let(:group) { attribute.new(column_name: "group_id", name: "group", type: :references, reference?: true) }

  it "lists the columns" do
    expect(fields.columns).to eq(%w[total_cents group_id])
  end

  it "writes a schema property per attribute" do
    expect(fields.property_lines).to eq(["total_cents: { type: :integer }", "group_id: { type: :integer }"])
  end

  it "falls back to a string schema for an unknown type" do
    expect(described_class.new([attribute.new(column_name: "n", type: :json)]).property_lines)
      .to eq(["n: { type: :string }"])
  end

  it "writes a required rule per attribute to create" do
    expect(fields.contract_lines("create"))
      .to eq(%w[required(:total_cents).filled(:integer) required(:group_id).filled(:integer)])
  end

  it "writes an optional rule per attribute to update" do
    expect(fields.contract_lines("update").first).to eq("optional(:total_cents).filled(:integer)")
  end

  it "creates the parent of each reference" do
    expect(fields.valid_attributes(":order")).to eq("attributes_for(:order).merge(group_id: create(:group).id)")
  end

  it "lists the references" do
    expect(fields.parents.map(&:name)).to eq(%w[group])
  end

  it "matches the nil that factory_bot writes for a reference" do
    expect(fields.parents.first.nil_pattern).to match("  group { nil }")
  end

  it "builds from the attributes given" do
    expect(described_class.build([total], "Order").columns).to eq(%w[total_cents])
  end

  it "is empty without attributes" do
    expect(described_class.new([])).to be_empty
  end
end
