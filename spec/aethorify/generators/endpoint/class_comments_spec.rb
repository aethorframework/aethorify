# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/class_comments"
require_relative "../../../../lib/aethorify/generators/endpoint/app"
require_relative "../../../../lib/aethorify/generators/endpoint/layout"
require_relative "../../../../lib/aethorify/generators/endpoint/names"

RSpec.describe Aethorify::Generators::Endpoint::ClassComments do
  include TmpRoot

  subject(:comments) { described_class.new(names, layout, Aethorify::Generators::Endpoint::App.new(root)) }

  let(:names) do
    Aethorify::Generators::Endpoint::Names.new(
      class_name: "Order",
      singular_name: "order",
      plural_name: "orders",
      api_version: "v1",
    )
  end

  let(:layout) do
    Aethorify::Generators::Endpoint::Layout.new(
      class_path: [],
      file_name: "order",
      plural_file_name: "orders",
      api_version: "v1",
    )
  end

  def write(path, body)
    full = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, body)
  end

  it "comments the model Rails wrote" do
    write("app/models/order.rb", "# frozen_string_literal: true\n\nclass Order < ApplicationRecord\nend\n")
    commented = "# frozen_string_literal: true\n\n# Order: the model the V1::OrdersController endpoints read and write." \
      "\nclass Order < ApplicationRecord\nend\n"
    expect(comments.changes).to eq([["app/models/order.rb", commented]])
  end

  it "comments the controller" do
    write("app/controllers/v1/orders_controller.rb", "class V1::OrdersController < ApplicationController\nend\n")
    expect(comments.changes.to_h.fetch("app/controllers/v1/orders_controller.rb"))
      .to start_with("# The JSON:API endpoints of Order.\nclass V1::OrdersController")
  end

  it "leaves a class that has a comment" do
    write("app/models/order.rb", "# Our orders.\nclass Order < ApplicationRecord\nend\n")
    expect(comments.changes).to be_empty
  end

  it "skips a file the app does not have" do
    expect(comments.changes).to be_empty
  end
end
