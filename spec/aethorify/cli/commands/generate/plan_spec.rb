# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::Generate::Plan do
  def steps(*args)
    described_class.new(args).steps
  end

  describe "#steps" do
    let(:model_step) { %w[model Group name:string] }
    let(:entity_step) { %w[model Order total:decimal --no-helper] }
    let(:actions_step) { %w[aethor:endpoint Order total:decimal --actions index show] }

    let(:endpoint_step) do
      ["aethor:endpoint", "Group", "name:string", "--actions", *described_class::CRUD]
    end

    it "turns resource into Rails' model plus the five actions, which Rails does not write" do
      expect(steps("resource", "Group", "name:string")).to eq([model_step, endpoint_step])
    end

    it "gives the options the user wrote to Rails" do
      expect(steps("resource", "Group", "--no-migration").first).to eq(%w[model Group --no-migration])
    end

    it "turns entity into Rails' model, with no actions unless they are asked for" do
      expect(steps("entity", "Order", "total:decimal"))
        .to eq([%w[model Order total:decimal], %w[aethor:endpoint Order total:decimal]])
    end

    it "gives entity's actions to the Aethor layer and not to Rails" do
      expect(steps("entity", "Order", "total:decimal", "--actions", "index", "show", "--no-helper"))
        .to eq([entity_step, actions_step])
    end

    context "with an API version" do
      it "gives it to the Aethor layer of resource and not to Rails" do
        expect(steps("resource", "Group", "name:string", "--api-version", "v2"))
          .to eq([model_step, [*endpoint_step, "--api-version", "v2"]])
      end

      it "reads the version written with an equals sign" do
        expect(steps("resource", "Group", "name:string", "--api-version=v2").last).to end_with("--api-version", "v2")
      end

      it "gives it to the Aethor layer of entity" do
        expect(steps("entity", "Order", "total:decimal", "--api-version", "v2", "--actions", "index", "show", "--no-helper"))
          .to eq([entity_step, [*actions_step, "--api-version", "v2"]])
      end

      it "gives it to the generator of endpoint" do
        expect(steps("endpoint", "get", "orders", "--api-version", "v2"))
          .to eq([%w[aethor:endpoint orders --collection --actions index --api-version v2]])
      end

      it "puts the controller of a page in that version" do
        expect(steps("page", "Health", "show", "--api-version", "v2"))
          .to eq([%w[controller v2/Health show --no-request-specs], %w[aethor:page v2/Health show]])
      end
    end

    context "with operations" do
      %w[-o --operations].each do |flag|
        it "gives #{flag} of resource to the Aethor layer and not to Rails" do
          expect(steps("resource", "Group", "name:string", flag))
            .to eq([model_step, [*endpoint_step, "--operations"]])
        end
      end

      it "gives -o of entity to the Aethor layer and not to Rails" do
        expect(steps("entity", "Order", "total:decimal", "--actions", "index", "show", "-o", "--no-helper"))
          .to eq([entity_step, [*actions_step, "--operations"]])
      end

      it "keeps the attributes when -o comes before --actions" do
        expect(steps("entity", "Order", "total:decimal", "-o", "--actions", "index", "show", "--no-helper"))
          .to eq([entity_step, [*actions_step, "--operations"]])
      end

      it "gives -o of endpoint to the generator" do
        expect(steps("endpoint", "post", "orders", "-o"))
          .to eq([%w[aethor:endpoint orders --collection --actions create --operations]])
      end

      it "leaves the options of other generators alone" do
        expect(steps("model", "Group", "-o")).to eq([%w[model Group -o]])
      end
    end

    it "turns page into Rails' controller inside the first version, plus the actions" do
      expect(steps("page", "Health", "show", "ping"))
        .to eq([%w[controller v1/Health show ping --no-request-specs], %w[aethor:page v1/Health show ping]])
    end

    it "leaves a page that names its version as it is" do
      expect(steps("page", "v2/Health", "show").first).to eq(%w[controller v2/Health show --no-request-specs])
    end

    {
      %w[get orders] => "index",
      %w[get orders/:id] => "show",
      %w[post orders] => "create",
      %w[patch orders/:id] => "update",
      %w[put orders/:id] => "update",
      %w[delete orders/:id] => "destroy"
    }.each do |(verb, path), action|
      it "maps `#{verb} #{path}` to #{action}" do
        expect(steps("endpoint", verb, path))
          .to eq([["aethor:endpoint", "orders", "--collection", "--actions", action]])
      end
    end

    it "gives the attributes of an endpoint to the generator" do
      expect(steps("endpoint", "POST", "orders", "total:decimal"))
        .to eq([%w[aethor:endpoint orders total:decimal --collection --actions create]])
    end

    it "rejects a delete on a collection path" do
      expect { steps("endpoint", "delete", "orders") }.to raise_error(described_class::Error, /no action for/)
    end

    it "rejects a post on a member path" do
      expect { steps("endpoint", "post", "orders/:id") }.to raise_error(described_class::Error, /no action for/)
    end

    it "asks for the verb and the path" do
      expect { steps("endpoint") }.to raise_error(described_class::Error, /usage: aethorify g endpoint/)
    end

    it "asks Rails for the help of the generator behind resource" do
      expect(steps("resource", "--help")).to eq([%w[model --help]])
    end

    it "asks Rails for the help of the generator behind endpoint" do
      expect(steps("endpoint", "--help")).to eq([%w[aethor:endpoint --help]])
    end

    it "passes every other generator as it is" do
      expect(steps("model", "Tag", "label:string")).to eq([%w[model Tag label:string]])
    end
  end

  describe "#layer" do
    it "names the Aethor generator of a command" do
      expect(described_class.new(%w[page Health]).layer).to eq("aethor:page")
    end

    it "is nil for a command without an Aethor generator" do
      expect(described_class.new(%w[model Tag]).layer).to be_nil
    end
  end
end
