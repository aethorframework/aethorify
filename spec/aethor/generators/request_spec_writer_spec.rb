# frozen_string_literal: true

# The writer is installed in apps as a template; it is plain Ruby, so it is loaded from there.
load File.join(Aethorify::Standardize::Templates::ROOT, "docs/generators/aethor/endpoint/request_spec_writer.rb.tt")

RSpec.describe Aethor::Generators::RequestSpecWriter do
  subject(:writer) do
    described_class.new(
      route: "/orders",
      names: { class_name: "Order", tag: "Orders", singular: "order", plural: "orders", type: "orders" },
      factory: ":order",
      properties: ["total: { type: :string }"],
      valid_attributes: "attributes_for(:order)"
    )
  end

  def call(source, *actions)
    writer.call(source, actions)
  end

  describe "#call without a spec" do
    let(:spec) { call(nil, "index", "create") }
    let(:member) { call(nil, "show", "destroy") }

    it "writes a valid Ruby file" do
      expect { RubyVM::InstructionSequence.compile(spec) }.not_to raise_error
    end

    it "documents the collection path with the actions asked for" do
      expect(spec).to include('path "/orders" do', 'get("List orders")', 'post("Create order")')
    end

    it "leaves out the actions that were not asked for" do
      expect(spec).not_to include("Show order", "{id}")
    end

    it "defines the schemas the actions use" do
      expect(spec)
        .to include("attributes_schema = {", "resource_schema = {", "collection_schema = {", "body_schema = {")
    end

    it "defines the dependencies of those schemas" do
      expect(spec).to include("document_schema = {", "errors_schema = {", "media_type =")
    end

    it "documents the member path with its id" do
      expect(member)
        .to include('path "/orders/{id}" do', "parameter name: :id", 'get("Show order")', 'delete("Delete order")')
    end

    it "leaves out the schemas the member actions do not use" do
      expect(member).not_to include("collection_schema", "body_schema")
    end

    it "writes the same file whatever the order of the actions" do
      expect(call(nil, "destroy", "index", "show")).to eq(call(nil, "index", "show", "destroy"))
    end
  end

  describe "#call with an existing spec" do
    let(:existing) { call(nil, "index", "create").sub('tags "Orders"', 'tags "Mine"') }
    let(:with_update) { call(call(existing, "show"), "update") }
    let(:repeated) { call(existing, "index", "create", "show") }
    let(:with_destroy) { call(existing, "destroy") }

    it "adds the operation to the path block that exists" do
      expect(call(existing, "index", "create", "destroy"))
        .to include('path "/orders/{id}" do', 'delete("Delete order")')
    end

    it "adds an operation to a path that already has others" do
      expect(with_update).to include('get("Show order")', 'patch("Update order")')
    end

    it "does not repeat the path of an operation it adds" do
      expect(with_update.scan('path "/orders/{id}"').size).to eq(1)
    end

    it "keeps what is there, including the edits of the user" do
      expect(call(existing, "show")).to include('tags "Mine"')
    end

    it "does not repeat an operation" do
      expect(repeated.scan('get("List orders")').size).to eq(1)
    end

    it "does not repeat a schema" do
      expect(repeated.scan("errors_schema = {").size).to eq(1)
    end

    it "writes the same file when run again with the same actions" do
      expect(call(repeated, "index", "create", "show")).to eq(repeated)
    end

    it "adds only the schemas that are missing" do
      expect(with_destroy.scan("attributes_schema = {").size).to eq(1)
    end

    it "adds the operation whose schemas were missing" do
      expect(with_destroy).to include('delete("Delete order")')
    end

    it "stays valid Ruby" do
      expect { RubyVM::InstructionSequence.compile(call(existing, "show", "update", "destroy")) }
        .not_to raise_error
    end

    it "fails when the spec has no closing end" do
      expect { call("RSpec.describe 'x' do\n", "show") }.to raise_error(ArgumentError, /no closing/)
    end
  end
end
