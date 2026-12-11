# frozen_string_literal: true

require "runtime_helper"

RSpec.describe Aethorify::JsonApi, type: :controller do
  let(:document) { response.parsed_body }
  let(:error) { document.fetch("errors").first }

  let(:thing_class) do
    Class.new do
      include ActiveModel::Model

      attr_accessor :id, :name

      validates :name, presence: true
    end
  end

  let(:blueprint) do
    Class.new(ApplicationBlueprint) do
      identifier :id
      field :name
    end
  end

  let(:contract) do
    Class.new(ApplicationContract) do
      params do
        required(:data).hash do
          required(:attributes).hash { required(:name).filled(:string) }
        end
      end
    end
  end

  controller(ApplicationController) do
    def show
      render_jsonapi(ProbeBlueprint, ProbeThing.new(id: 7, name: "Ana"), status: :created)
    end

    def missing
      raise ActiveRecord::RecordNotFound
    end

    def parameter
      params.require(:thing)
    end

    def invalid
      raise ActiveRecord::RecordInvalid, ProbeThing.new.tap(&:validate)
    end

    def crash
      render_internal_server_error(StandardError.new("boom"))
    end

    def validated
      attributes = validated_attributes(ProbeContract)
      render(json: attributes) if attributes
    end

    def success
      render_result(Dry::Monads::Result::Success.new(ProbeThing.new(id: 7, name: "Ana")), ProbeBlueprint)
    end

    def failure
      render_result(Dry::Monads::Result::Failure.new(:not_found), ProbeBlueprint)
    end

    def failed_validation
      render_failure([:invalid, ProbeContract.new.call({}).errors])
    end

    def unknown_failure
      render_failure(:unexpected)
    end
  end

  before do
    testable_routes = %w[
      show
      missing
      parameter
      invalid
      crash
      validated
      success
      failure
      failed_validation
      unknown_failure
    ]
    stub_const("ProbeThing", thing_class)
    stub_const("ProbeBlueprint", blueprint)
    stub_const("ProbeContract", contract)
    routes.draw do
      testable_routes.each { |action| get(action => "anonymous##{action}") }
    end
  end

  describe "#render_jsonapi" do
    before do
      get :show
    end

    it "responds with the status asked for" do
      expect(response).to have_http_status(:created)
    end

    it "responds with the JSON:API media type" do
      expect(response.media_type).to eq(described_class::MEDIA_TYPE)
    end

    it "renders the record as a resource object under data" do
      expect(document.fetch("data")).to eq("id" => "7", "type" => "probe-things", "attributes" => { "name" => "Ana" })
    end
  end

  describe "#render_result" do
    it "renders the resource of a Success" do
      get :success
      expect(document.dig("data", "id")).to eq("7")
    end

    it "renders the Failure of an operation" do
      get :failure
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "#render_failure" do
    it "renders a 422 error per failed rule of a contract" do
      get :failed_validation
      expect(error).to include("status" => "422", "source" => { "pointer" => "/data" })
    end

    it "raises for a Failure it has no response for" do
      expect { get :unknown_failure }.to raise_error(ArgumentError, /no HTTP response for failure :unexpected/)
    end
  end

  describe "#validated_attributes" do
    it "returns the validated attributes" do
      get :validated, params: { data: { attributes: { name: "Ana" } } }
      expect(document).to eq("name" => "Ana")
    end

    it "renders a 422 pointing at the invalid attribute" do
      get :validated, params: { data: { attributes: { name: "" } } }
      expect(error).to include("status" => "422", "source" => { "pointer" => "/data/attributes/name" })
    end
  end

  describe "errors" do
    it "renders RecordNotFound as a 404" do
      get :missing
      expect(error).to eq("status" => "404", "title" => "Not Found")
    end

    it "renders ParameterMissing as a 400 with the reason" do
      get :parameter
      expect(error).to include("status" => "400", "detail" => a_string_matching(/param is missing/))
    end

    it "renders RecordInvalid as a 422 pointing at the attribute" do
      get :invalid
      expect(error).to include("status" => "422", "source" => { "pointer" => "/data/attributes/name" })
    end

    it "renders an unexpected error as a 500 without its message" do
      get :crash
      expect(error).to eq("status" => "500", "title" => "Internal Server Error")
    end
  end
end
