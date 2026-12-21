# frozen_string_literal: true

RSpec.describe Aethorify::Apply::RubyCode do
  let(:installed) do
    <<~RUBY
      Rswag::Api.configure do |c|

        # Where the documents are
        c.openapi_root = Rails.root.to_s + '/swagger'
        c.hosts = %w[a b]
      end
    RUBY
  end

  # The same file after `rubocop -a`, with other comments.
  let(:reformatted) do
    <<~RUBY
      # frozen_string_literal: true

      Rswag::Api.configure do |c|
        c.openapi_root = Rails.root.to_s + "/swagger"
        c.hosts = %w[a b]
      end
      =begin
      notes
      =end
    RUBY
  end

  describe ".of" do
    it "is the same for the file reformatted, with other comments" do
      expect(described_class.of(reformatted)).to eq(described_class.of(installed))
    end

    it "is the same with the arguments of a call in parentheses" do
      expect(described_class.of(%(config.expect_with(:rspec)\n)))
        .to eq(described_class.of(%(config.expect_with :rspec\n)))
    end

    it "differs when the code does" do
      expect(described_class.of(installed.sub("/swagger", "/docs"))).not_to eq(described_class.of(installed))
    end

    it "is nil for a file that is not Ruby" do
      expect(described_class.of("def (")).to be_nil
    end
  end

  describe ".names" do
    it "lists the names the code uses" do
      expect(described_class.names(installed)).to include("Rswag", "openapi_root")
    end

    it "leaves out the names in comments" do
      expect(described_class.names(%(# c.swagger_filter = nil\nx = 1\n))).to eq(["x"])
    end

    it "lists the keys of a hash without their colon" do
      expect(described_class.names(%({ title: "x" }\n))).to include("title")
    end
  end
end
