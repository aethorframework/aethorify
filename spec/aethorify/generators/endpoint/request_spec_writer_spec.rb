# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/request_spec_writer"

RSpec.describe Aethorify::Generators::Endpoint::RequestSpecWriter do
  subject(:writer) do
    described_class.new(
      route: resource.fetch(:route),
      schemas: Aethorify::Generators::Endpoint::RequestSpecSchemas.new(
        resource.dig(:names, :type),
        resource.fetch(:properties),
        resource[:components],
      ),
      operations: Aethorify::Generators::Endpoint::RequestSpecOperations.new(
        resource.fetch(:names),
        resource.fetch(:factory),
        "attributes_for(#{resource.fetch(:factory)})",
      )
    )
  end

  let(:resource) do
    {
      route: "/orders",
      names: { class_name: "Order", tag: "Orders", singular: "order", plural: "orders", type: "orders" },
      factory: ":order",
      properties: ["total: { type: :string }"],
    }
  end

  def call(source, *actions)
    writer.call(source, actions)
  end

  describe "#call without a spec" do
    let(:spec) { call(nil, "index", "create") }
    let(:member) { call(nil, "show", "destroy") }

    let(:names) do
      [
        'operationId "listOrders"',
        'operationId "createOrder"',
        'operationId "showOrder"',
        'operationId "updateOrder"',
        'operationId "deleteOrder"',
      ]
    end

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

    it "gives each operation an id an SDK can name a method after" do
      expect(call(nil, "index", "create", "show", "update", "destroy")).to include(*names)
    end

    it "refers to the shared JSON:API errors schema" do
      expect(member).to include(%(errors_schema = { "$ref" => "#/components/schemas/JsonApiErrors" }))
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

  context "with a namespaced resource" do
    let(:resource) do
      {
        route: "/admin/orders",
        names: {
          class_name: "Admin::Order",
          tag: "Admin::Orders",
          singular: "order",
          plural: "orders",
          type: "orders",
        },
        factory: ":admin_order",
        properties: [],
      }
    end

    it "keeps the namespace in the operation id" do
      expect(writer.call(nil, %w[index show]))
        .to include('operationId "listAdminOrders"', 'operationId "showAdminOrder"')
    end
  end

  context "with named schemas" do
    let(:resource) { super().merge(components: "Order") }
    let(:spec) { writer.call(nil, %w[index create show]) }

    it "refers to the named schemas of the resource" do
      expect(spec).to include(
        %(collection_schema = { "$ref" => "#/components/schemas/OrderCollection" }),
        %(document_schema = { "$ref" => "#/components/schemas/OrderDocument" }),
        %(body_schema = { "$ref" => "#/components/schemas/OrderPayload" })
      )
    end

    it "leaves the attributes and the resource to the named schemas" do
      expect(spec).not_to include("attributes_schema", "resource_schema")
    end

    it "still writes a valid Ruby file" do
      expect { RubyVM::InstructionSequence.compile(spec) }.not_to raise_error
    end
  end
end
