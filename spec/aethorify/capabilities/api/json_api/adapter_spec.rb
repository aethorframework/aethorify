# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Api::JsonApi::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:context) { Aethorify::Apply::Context.new(root: root) }
  let(:controller) { File.join(root, "app/controllers/application_controller.rb") }

  before do
    FileUtils.mkdir_p(File.dirname(controller))
    File.write(controller, "class ApplicationController < ActionController::API\nend\n")
  end

  it "includes the gem's concern in ApplicationController" do
    adapter.apply
    expect(File.read(controller)).to include("include Aethorify::JsonApi")
  end

  it "keeps ApplicationController on a concern the app changed" do
    File.write(controller, "class ApplicationController < ActionController::API\n  include JsonApi\nend\n")
    FileUtils.mkdir_p(File.join(root, "app/controllers/concerns"))
    File.write(File.join(root, "app/controllers/concerns/json_api.rb"), "module JsonApi\n  # ours\nend\n")
    adapter.apply
    expect(File.read(controller)).to eq("class ApplicationController < ActionController::API\n  include JsonApi\nend\n")
  end

  describe "#present?" do
    it "is true once ApplicationController includes the concern" do
      adapter.apply
      expect(adapter.present?).to be(true)
    end

    # An app with its own bases, but a controller that never included the concern.
    it "is false while ApplicationController lacks the concern" do
      adapter.apply
      File.write(controller, "class ApplicationController < ActionController::API\nend\n")
      expect(adapter.present?).to be(false)
    end
  end

  it "writes the blueprint and contract bases" do
    adapter.apply
    written = Dir.glob("app/{blueprints,contracts}/*.rb", base: root)
    expect(written)
      .to contain_exactly("app/blueprints/application_blueprint.rb", "app/contracts/application_contract.rb")
  end
end
