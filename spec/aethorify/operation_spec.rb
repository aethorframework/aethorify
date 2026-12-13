# frozen_string_literal: true

require "runtime_helper"

RSpec.describe Aethorify::Operation do
  # An operation whose `call` runs +body+ in the operation, so the protected helpers are reachable.
  def operation(&body)
    Class.new(described_class) { define_method(:call) { |input| instance_exec(input, &body) } }
  end

  let(:contract) do
    Class.new(ApplicationContract) do
      params { required(:name).filled(:string) }
    end
  end

  describe ".expects" do
    it "is empty by default" do
      expect(Class.new(described_class).expected_keys).to eq([])
    end

    it "adds the keys without repeating them" do
      klass = Class.new(described_class) { expects :a, :b }.tap { |op| op.expects(:b, :c) }
      expect(klass.expected_keys).to eq(%i[a b c])
    end

    it "does not change the keys of the parent class" do
      Class.new(described_class) { expects :a }
      expect(described_class.expected_keys).to eq([])
    end
  end

  describe ".promises" do
    it "is empty by default" do
      expect(Class.new(described_class).promised_keys).to eq([])
    end

    it "adds the keys without repeating them" do
      klass = Class.new(described_class) { promises :a }.tap { |op| op.promises(:a, :b) }
      expect(klass.promised_keys).to eq(%i[a b])
    end
  end

  describe "#validate" do
    let(:validator) do
      schema = contract
      operation { |input| step(validate(schema, input)) }
    end

    it "returns the validated attributes as a Success" do
      expect(validator.new.call(name: "Ana")).to eq(Dry::Monads::Success(name: "Ana"))
    end

    it "returns Failure([:invalid, errors]) when the input is invalid" do
      expect(validator.new.call({}).failure).to match([:invalid, have_attributes(to_h: { name: ["is missing"] })])
    end
  end

  describe "#all_records" do
    let(:model) { class_double(ActiveRecord::Base) }
    let(:lister) { operation { step(all_records(ListedModel)) } }

    before do
      stub_const("ListedModel", model)
    end

    it "returns every record as a Success" do
      allow(model).to receive(:all).and_return(:relation)
      expect(lister.new.call(nil)).to eq(Dry::Monads::Success(:relation))
    end
  end

  describe "#find_record" do
    let(:model) { class_double(ActiveRecord::Base) }
    let(:finder) { operation { |id| step(find_record(FinderModel, id)) } }

    before do
      stub_const("FinderModel", model)
    end

    it "returns the record as a Success" do
      allow(model).to receive(:find_by).with(id: 7).and_return(:record)
      expect(finder.new.call(7)).to eq(Dry::Monads::Success(:record))
    end

    it "returns Failure(:not_found) when there is no record" do
      allow(model).to receive(:find_by).with(id: 7).and_return(nil)
      expect(finder.new.call(7)).to eq(Dry::Monads::Failure(:not_found))
    end
  end
end
