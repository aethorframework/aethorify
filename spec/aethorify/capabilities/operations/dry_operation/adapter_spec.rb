# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Operations::DryOperation::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:gemfile) { File.join(root, "Gemfile") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  before do
    File.write(gemfile, %(source "https://rubygems.org"\ngem "rails"\n))
  end

  describe "#apply" do
    before { adapter.apply }

    it "writes an ApplicationOperation that inherits from the gem's" do
      expect(File.read(File.join(root, "app/operations/application_operation.rb")))
        .to include("class ApplicationOperation < Aethorify::Operation")
    end

    it "writes an ApplicationOrganizer on ApplicationOperation with the gem's organizer" do
      expect(File.read(File.join(root, "app/operations/application_organizer.rb")))
        .to include("class ApplicationOrganizer < ApplicationOperation", "include Aethorify::Organizer")
    end

    it "leaves OperationContext to the gem" do
      expect(File).not_to exist(File.join(root, "app/operations/operation_context.rb"))
    end

    it "adds the aethorify gem" do
      expect(File.read(gemfile)).to include(%(gem "aethorify", "~> 0.1"\n))
    end
  end

  describe "#present?" do
    it "is false while the Gemfile lacks aethorify, as in an app an older aethorify set up" do
      adapter.apply
      File.write(gemfile, %(source "https://rubygems.org"\ngem "rails"\n))
      expect(adapter.present?).to be(false)
    end

    it "is true with the files and the gem" do
      adapter.apply
      expect(adapter.present?).to be(true)
    end
  end
end
