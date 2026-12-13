# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/app"

RSpec.describe Aethorify::Generators::Endpoint::App do
  subject(:app) { described_class.new(root) }

  let(:root) { Dir.mktmpdir }

  after do
    FileUtils.remove_entry(root)
  end

  def write(path, text)
    full = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, text)
  end

  it "reads a file of the app" do
    write("a/b.rb", "x")
    expect(app.read("a/b.rb")).to eq("x")
  end

  it "reads nothing from a file that is not there" do
    expect(app.read("a/b.rb")).to be_nil
  end

  it "writes a file of the app" do
    write("a/b.rb", "x")
    app.write("a/b.rb", "y")
    expect(File.read(File.join(root, "a/b.rb"))).to eq("y")
  end

  it "has no named schemas without the module" do
    expect(app).not_to be_components
  end

  it "has no named schemas when swagger_helper.rb does not load them" do
    write(described_class::OPENAPI_COMPONENTS, "module OpenapiComponents; end")
    write(described_class::SWAGGER_HELPER, "require 'rswag'")
    expect(app).not_to be_components
  end

  it "has named schemas when swagger_helper.rb loads the module" do
    write(described_class::OPENAPI_COMPONENTS, "module OpenapiComponents; end")
    write(described_class::SWAGGER_HELPER, "OpenapiComponents.schemas")
    expect(app).to be_components
  end
end
