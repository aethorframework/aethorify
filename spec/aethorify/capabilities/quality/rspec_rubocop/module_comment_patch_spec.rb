# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Quality::RspecRubocop::ModuleCommentPatch do
  subject(:patch) { described_class.new("ApplicationRecord", "Base of every model.") }

  describe "#apply" do
    it "adds the comment above the class" do
      body = "# frozen_string_literal: true\n\nclass ApplicationRecord < ActiveRecord::Base\nend\n"
      expect(patch.apply(body)).to eq(
        "# frozen_string_literal: true\n\n# Base of every model.\nclass ApplicationRecord < ActiveRecord::Base\nend\n"
      )
    end

    it "keeps the indentation of a nested class" do
      patch = described_class.new("Application", "The app.")
      body = "module Core\n  class Application < Rails::Application\n  end\nend\n"
      expect(patch.apply(body))
        .to eq("module Core\n  # The app.\n  class Application < Rails::Application\n  end\nend\n")
    end

    it "leaves a class that already has a comment" do
      body = "# Mine.\nclass ApplicationRecord < ActiveRecord::Base\nend\n"
      expect(patch.apply(body)).to eq(body)
    end

    it "is idempotent" do
      body = "class ApplicationRecord < ActiveRecord::Base\nend\n"
      expect(patch.apply(patch.apply(body))).to eq(patch.apply(body))
    end

    it "leaves a file without the class" do
      body = "class Other\nend\n"
      expect(patch.apply(body)).to eq(body)
    end

    it "does not match a class whose name only starts the same" do
      body = "class ApplicationRecordExtras\nend\n"
      expect(patch.apply(body)).to eq(body)
    end
  end
end
