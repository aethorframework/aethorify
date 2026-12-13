# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Quality::RspecRubocop::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:gemfile) { File.join(root, "Gemfile") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  before do
    File.write(gemfile, %(source "https://rubygems.org"\ngem "rails"\ngem "image_processing", "~> 1.2"\n))
    FileUtils.mkdir_p(File.join(root, "app/jobs"))
    File.write(File.join(root, "app/jobs/application_job.rb"), "class ApplicationJob < ActiveJob::Base\nend\n")
    adapter.apply
  end

  it "takes test data from factories, not fixtures" do
    expect(File.read(File.join(root, "spec/rails_helper.rb"))).not_to include("fixture_paths")
  end

  it "writes a spec that lints every factory" do
    expect(File.read(File.join(root, "spec/factory_bot_spec.rb"))).to include("lint(traits: true")
  end

  it "adds the gems to their groups" do
    expect(File.read(gemfile)).to include(%(gem "rspec-rails", "~> 8.0"), %(gem "simplecov", "~> 1.3", require: false))
  end

  it "rewrites the image_processing line Rails writes" do
    expect(File.read(gemfile)).not_to include(%(gem "image_processing", "~> 1.2"))
  end

  it "describes the base classes Rails generates" do
    expect(File.read(File.join(root, "app/jobs/application_job.rb")))
      .to start_with("# Base of every background job.\n")
  end
end
