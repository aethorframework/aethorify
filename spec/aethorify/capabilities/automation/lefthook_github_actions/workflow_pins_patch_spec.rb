# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Automation::LefthookGithubActions::WorkflowPinsPatch do
  describe ".template_majors" do
    it "reads the majors the deploy templates pin" do
      expect(described_class.template_majors).to include("actions/checkout" => 7, "ruby/setup-ruby" => 1)
    end
  end

  describe ".apply" do
    it "moves an older floating pin to the major of the templates" do
      expect(described_class.apply("      - uses: actions/checkout@v6\n"))
        .to eq("      - uses: actions/checkout@v7\n")
    end

    it "keeps a trailing comment" do
      expect(described_class.apply("uses: actions/checkout@v6 # code\n")).to eq("uses: actions/checkout@v7 # code\n")
    end

    it "leaves a pin already at the major of the templates" do
      body = "uses: ruby/setup-ruby@v1\n"
      expect(described_class.apply(body)).to eq(body)
    end

    it "leaves a dotted pin" do
      body = "uses: actions/checkout@v6.1.0\n"
      expect(described_class.apply(body)).to eq(body)
    end

    it "leaves a SHA pin" do
      body = "uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v6\n"
      expect(described_class.apply(body)).to eq(body)
    end

    it "leaves an action the templates do not use" do
      body = "uses: actions/cache@v3\n"
      expect(described_class.apply(body)).to eq(body)
    end
  end
end
