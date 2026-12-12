# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Automation::LefthookGithubActions::Actions::Rewriter do
  describe ".apply" do
    subject(:result) { described_class.apply(body, latest: latest) }

    let(:body) { workflow }
    let(:rewritten) { result[0] }
    let(:changes) { result[1] }

    let(:latest) do
      Aethorify::Capabilities::Automation::LefthookGithubActions::Actions::Latest.new(
        resolver: lambda { |action|
          {
            "docker/setup-buildx-action" => [[3, 9, 0], [4, 0, 0], [4, 1, 3], [4]],
            "docker/login-action" => [[3, 1, 0], [4, 0, 0], [4]],
            "actions/checkout" => [[4, 2, 2], [4, 3, 0], [7, 0, 1], [7]],
            "ruby/setup-ruby" => [[1, 200, 0], [1]]
          }[action]
        }
      )
    end

    context "with floating major pins" do
      let(:workflow) do
        <<~YAML
          on: pull_request
          jobs:
            build:
              steps:
                - uses: actions/checkout@v4
                - uses: docker/setup-buildx-action@v3
                - uses: docker/login-action@v3
                - uses: ruby/setup-ruby@v1
        YAML
      end

      it "bumps only majors that have a newer release" do
        expect(rewritten)
          .to include("actions/checkout@v7")
          .and include("docker/setup-buildx-action@v4")
          .and include("docker/login-action@v4")
          .and include("ruby/setup-ruby@v1")
      end

      it "records a bump for each rewritten pin" do
        expect(changes.map(&:status)).to eq(%i[bumped bumped bumped])
      end
    end

    context "with SHA pins" do
      let(:workflow) do
        <<~YAML
          steps:
            - uses: actions/checkout@0123456789abcdef0123456789abcdef01234567
        YAML
      end

      it "leaves them unchanged" do
        expect(rewritten).to eq(workflow)
      end

      it "records no changes" do
        expect(changes).to be_empty
      end
    end

    context "with dotted pins" do
      let(:workflow) do
        <<~YAML
          steps:
            - uses: actions/checkout@v4.2.2 # keep comment
            - uses: ruby/setup-ruby@v1.200.0
        YAML
      end

      def update_scope
        described_class.apply(body, latest: latest, scope: :update)
      end

      it "upgrades them to the newest stable release, majors included" do
        expect(rewritten).to include("actions/checkout@v7.0.1 # keep comment").and include("ruby/setup-ruby@v1.200.0")
      end

      it "reports the upgrade" do
        expect(changes.map(&:bumped_message)).to eq(["actions/checkout: v4.2.2 → v7.0.1"])
      end

      it "updates them within their major when scope is :update" do
        expect(update_scope.first).to include("actions/checkout@v4.3.0 # keep comment")
      end

      it "reports the update when scope is :update" do
        expect(update_scope.last.map(&:bumped_message)).to eq(["actions/checkout: v4.2.2 → v4.3.0"])
      end
    end

    context "with floating pins and scope :update" do
      let(:workflow) { "steps:\n  - uses: actions/checkout@v4\n" }

      it "leaves them alone because they already follow their major" do
        expect(described_class.apply(body, latest: latest, scope: :update).first).to eq(workflow)
      end

      it "records no changes" do
        expect(described_class.apply(body, latest: latest, scope: :update).last).to be_empty
      end
    end

    context "with pull_request_target and checkout bump" do
      let(:workflow) do
        <<~YAML
          on: pull_request_target
          jobs:
            job:
              steps:
                - uses: actions/checkout@v4
        YAML
      end

      it "keeps the checkout pin" do
        expect(rewritten).to include("actions/checkout@v4")
      end

      it "soft-skips the known-breaking checkout major" do
        expect(changes)
          .to contain_exactly(have_attributes(status: :soft_skipped, action: "actions/checkout", to_major: 7))
      end
    end

    context "with deprecated setup-buildx install input" do
      let(:workflow) do
        <<~YAML
          steps:
            - uses: docker/setup-buildx-action@v3
              with:
                install: true
        YAML
      end

      it "keeps the setup-buildx pin" do
        expect(rewritten).to include("docker/setup-buildx-action@v3")
      end

      it "soft-skips until install is removed" do
        expect(changes.first).to have_attributes(status: :soft_skipped, action: "docker/setup-buildx-action")
      end
    end

    context "when latest cannot be resolved" do
      let(:latest) { Aethorify::Capabilities::Automation::LefthookGithubActions::Actions::Latest.new(resolver: ->(_action) {}) }
      let(:workflow) { "steps:\n  - uses: docker/setup-buildx-action@v3\n" }

      it "leaves the pin" do
        expect(rewritten).to eq(workflow)
      end

      it "records unresolved" do
        expect(changes).to contain_exactly(have_attributes(status: :unresolved))
      end
    end
  end
end
