# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Service::AethorYml::ApiBlock do
  let(:minimal) do
    <<~YAML
      # yaml-language-server: $schema=https://schema.aethorframework.org/service/v1.json
      apiVersion: aethorframework.org/v1
      kind: Service
      metadata:
        name: orders
      spec:
        runtime: rails
    YAML
  end

  def apply(body, *versions)
    described_class.new(versions).apply(body)
  end

  describe "#apply" do
    let(:preserved) do
      <<~YAML
        spec:
          api:
            openapi: /api-docs/v1/swagger.yaml
            # keep
            custom: 1
          database:
            engine: none
      YAML
    end

    it "writes only openapi for one version" do
      expect(apply(minimal, "v1")).to end_with("  api:\n    openapi: /api-docs/v1/swagger.yaml\n")
    end

    it "writes the newest as openapi" do
      expect(YAML.safe_load(apply(minimal, "v1", "v2")).dig("spec", "api", "openapi"))
        .to eq("/api-docs/v2/swagger.yaml")
    end

    it "writes every version, oldest first" do
      versions = YAML.safe_load(apply(minimal, "v1", "v2")).dig("spec", "api", "versions")
      expect(versions.map { |version| version["name"] }).to eq(%w[v1 v2])
    end

    it "changes nothing the second time" do
      once = apply(minimal, "v1", "v2")
      expect(apply(once, "v1", "v2")).to eq(once)
    end

    it "drops versions when only one is left" do
      expect(apply(apply(minimal, "v1", "v2"), "v1")).to eq(apply(minimal, "v1"))
    end

    it "changes nothing without versions" do
      expect(apply(minimal)).to eq(minimal)
    end

    it "changes nothing without a spec block" do
      expect(apply("kind: Service\n", "v1")).to eq("kind: Service\n")
    end

    it "keeps the rest of the file and its comments" do
      body = minimal.sub("  runtime: rails\n", "  runtime: rails # the only one\n  database:\n    engine: none\n")
      expect(apply(body, "v1", "v2")).to include("# the only one", "  database:\n    engine: none\n")
    end

    it "keeps the other keys of an api block the operator extended" do
      body = "spec:\n  api:\n    # keep\n    custom: 1\n    openapi: /old\n  database:\n    engine: none\n"
      expect(apply(body, "v1")).to eq(preserved)
    end

    context "when a list sits at the indent of its key" do
      let(:names) do
        YAML
          .safe_load(apply(compact, "v1", "v2", "v3"))
          .dig("spec", "api", "versions")
          .map { |version| version["name"] }
      end

      let(:compact) do
        <<~YAML
          spec:
            runtime: rails
            api:
              openapi: /api-docs/v2/swagger.yaml
              versions:
              - name: v1
                openapi: /api-docs/v1/swagger.yaml
              - name: v2
                openapi: /api-docs/v2/swagger.yaml
              custom:
              - a
              - b
        YAML
      end

      it "drops every item of the versions it replaces" do
        expect(YAML.safe_load(apply(compact, "v1")).dig("spec", "api"))
          .to include("openapi" => "/api-docs/v1/swagger.yaml")
      end

      it "leaves no version behind when only one is left" do
        expect(YAML.safe_load(apply(compact, "v1")).dig("spec", "api")).not_to include("versions")
      end

      it "keeps the whole list of another key" do
        expect(YAML.safe_load(apply(compact, "v1")).dig("spec", "api", "custom")).to eq(%w[a b])
      end

      it "writes the new versions once" do
        expect(names).to eq(%w[v1 v2 v3])
      end
    end

    context "when api holds an empty value on its own line" do
      %w[{} null ~ Null].each do |empty|
        it "fills the key it finds, not a second one, for `api: #{empty}`" do
          body = minimal.sub("  runtime: rails\n", "  runtime: rails\n  api: #{empty}\n")
          expect(apply(body, "v1").scan(/^  api:/).size).to eq(1)
        end
      end

      it "writes the versions under that key" do
        body = minimal.sub("  runtime: rails\n", "  runtime: rails\n  api: {}\n")
        expect(YAML.safe_load(apply(body, "v1", "v2")).dig("spec", "api", "openapi"))
          .to eq("/api-docs/v2/swagger.yaml")
      end

      it "keeps the comment of the line" do
        body = minimal.sub("  runtime: rails\n", "  runtime: rails\n  api: {} # served by rswag\n")
        expect(apply(body, "v1")).to include("  api: # served by rswag\n")
      end
    end

    context "when api holds a value on its own line that has content" do
      let(:inline) do
        minimal
          .sub("  runtime: rails\n", "  runtime: rails\n  api: { openapi: /api-docs/v1/swagger.yaml, custom: 1 }\n")
      end

      it "leaves the file as the operator wrote it" do
        expect(apply(inline, "v1", "v2")).to eq(inline)
      end
    end

    context "when the file ends without a newline" do
      let(:unterminated) { minimal.chomp }

      it "starts the new key on its own line" do
        expect(YAML.safe_load(apply(unterminated, "v1")).dig("spec", "api", "openapi"))
          .to eq("/api-docs/v1/swagger.yaml")
      end

      it "keeps the line it follows" do
        expect(YAML.safe_load(apply(unterminated, "v1")).dig("spec", "runtime")).to eq("rails")
      end

      it "ends the file with a newline" do
        expect(apply(unterminated, "v1")).to end_with("\n")
      end
    end

    it "follows the indentation the file uses" do
      body = "spec:\n    runtime: rails\n"
      expect(apply(body, "v1")).to end_with("    api:\n        openapi: /api-docs/v1/swagger.yaml\n")
    end
  end
end
