# frozen_string_literal: true

require "runtime_helper"

RSpec.describe Aethorify::Organizer do
  subject(:base) { ApplicationOrganizer }

  # An ApplicationOperation step that declares its keys and returns what +body+ returns.
  def operation(expects: [], promises: [], &body)
    Class.new(ApplicationOperation) do
      expects(*expects)
      promises(*promises)
      define_method(:call) { |context| instance_exec(context, &body) }
    end
  end

  # An organizer of +steps+ that declares its keys.
  def organizer(*steps, expects: [], promises: [])
    Class.new(base) do
      expects(*expects)
      promises(*promises)
      steps(*steps)
    end
  end

  let(:add_one) { operation(expects: [:doubled], promises: [:result]) { |context| { result: context.doubled + 1 } } }
  let(:flow) { organizer(double_number, add_one, expects: [:number], promises: [:result]) }

  let(:double_number) do
    operation(expects: [:number], promises: [:doubled]) { |context| { doubled: context.number * 2 } }
  end

  describe "#call" do
    it "runs the steps in order and returns the final context" do
      expect(flow.new.call(number: 2).value!.to_h).to eq(number: 2, doubled: 4, result: 5)
    end

    it "accepts an OperationContext as input" do
      expect(flow.new.call(Aethorify::OperationContext.new(number: 2)).value!.result).to eq(5)
    end

    it "returns the first Failure of a step" do
      failing = operation { step(Failure(:rejected)) }
      expect(organizer(failing).new.call).to eq(Dry::Monads::Failure(:rejected))
    end

    it "skips the steps after a Failure" do
      unreached = operation { raise "a step after a Failure must not run" }
      expect { organizer(operation { step(Failure(:rejected)) }, unreached).new.call }.not_to raise_error
    end

    it "runs the steps inside one transaction" do
      depth = operation(promises: [:depth]) { { depth: ActiveRecord::Base.connection.open_transactions } }
      expect(organizer(depth).new.call.value!.depth).to be > ActiveRecord::Base.connection.open_transactions
    end

    it "runs an organizer as a step of another one" do
      expect(organizer(flow, expects: [:number]).new.call(number: 1).value!.result).to eq(3)
    end

    it "raises ContractError when the input lacks an expected key" do
      expect { flow.new.call({}) }.to raise_error(described_class::ContractError, /expects number, missing/)
    end

    it "raises ContractError when a step does not return a promised key" do
      lying = operation(promises: [:value]) { {} }
      expect { organizer(lying).new.call }.to raise_error(described_class::ContractError, /promises value, missing/)
    end
  end

  describe ".check_keys" do
    it "passes when every expected key is provided" do
      expect { flow.check_keys }.not_to raise_error
    end

    it "raises ContractError when a step expects a key nobody provides" do
      broken = organizer(operation(expects: [:nothing]) { {} })
      expect { broken.check_keys }.to raise_error(described_class::ContractError, /expects nothing, missing/)
    end

    it "raises ContractError when the steps do not provide a promised key" do
      incomplete = organizer(promises: [:result])
      expect { incomplete.check_keys }.to raise_error(described_class::ContractError, /promises result, missing/)
    end
  end

  describe ".step_classes" do
    it "is empty without steps" do
      expect(organizer.step_classes).to eq([])
    end
  end
end
