# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::Generate::Plan do
  def steps(*args)
    described_class.new(args).steps
  end

  describe "#steps" do
    let(:scaffold_step) { %w[scaffold Group name:string --no-request-specs] }
    let(:resource_step) { %w[resource Order total:decimal --no-helper --no-request-specs] }
    let(:actions_step) { %w[aethor:endpoint Order total:decimal --actions index show --replace-controller] }

    let(:endpoint_step) do
      ["aethor:endpoint", "Group", "name:string", "--actions", *described_class::CRUD, "--replace-controller"]
    end

    it "turns resource into Rails' scaffold plus the five actions" do
      expect(steps("resource", "Group", "name:string")).to eq([scaffold_step, endpoint_step])
    end

    it "keeps the request specs option the user gave" do
      expect(steps("resource", "Group", "--request-specs").first).to eq(%w[scaffold Group --request-specs])
    end

    it "turns entity into Rails' resource, with no actions unless they are asked for" do
      expect(steps("entity", "Order", "total:decimal")).to eq(
        [%w[resource Order total:decimal --no-request-specs], %w[aethor:endpoint Order total:decimal]]
      )
    end

    it "gives entity's actions to the Aethor layer and not to Rails" do
      expect(steps("entity", "Order", "total:decimal", "--actions", "index", "show", "--no-helper"))
        .to eq([resource_step, actions_step])
    end

    context "with operations" do
      %w[-o --operations].each do |flag|
        it "gives #{flag} of resource to the Aethor layer and not to Rails" do
          expect(steps("resource", "Group", "name:string", flag))
            .to eq([scaffold_step, [*endpoint_step, "--operations"]])
        end
      end

      it "gives -o of entity to the Aethor layer and not to Rails" do
        expect(steps("entity", "Order", "total:decimal", "--actions", "index", "show", "-o", "--no-helper"))
          .to eq([resource_step, [*actions_step, "--operations"]])
      end

      it "keeps the attributes when -o comes before --actions" do
        expect(steps("entity", "Order", "total:decimal", "-o", "--actions", "index", "show", "--no-helper"))
          .to eq([resource_step, [*actions_step, "--operations"]])
      end

      it "gives -o of endpoint to the generator" do
        expect(steps("endpoint", "post", "orders", "-o"))
          .to eq([%w[aethor:endpoint orders --collection --actions create --operations]])
      end

      it "leaves the options of other generators alone" do
        expect(steps("model", "Group", "-o")).to eq([%w[model Group -o]])
      end
    end

    it "turns page into Rails' controller plus the actions" do
      expect(steps("page", "Health", "show", "ping"))
        .to eq([%w[controller Health show ping --no-request-specs], %w[aethor:page Health show ping]])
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
      expect(steps("resource", "--help")).to eq([%w[scaffold --help]])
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
