require 'spec_helper'

RSpec.describe RailsAiFront::Models::ModelRegistry do
  describe '.register' do
    it 'registers a model' do
      described_class.register('test-model', {
        model_id: 'test/model',
        size: :small
      })
      
      model = described_class.find('test-model')
      expect(model).not_to be_nil
      expect(model.model_id).to eq('test/model')
    end
  end

  describe '.find' do
    it 'finds a registered model' do
      model = described_class.find('Xenova/Phi-3-mini-4k-instruct-q4')
      expect(model).not_to be_nil
      expect(model).to be_a(RailsAiFront::Models::ModelConfig)
    end

    it 'returns nil for unknown model' do
      model = described_class.find('unknown-model')
      expect(model).to be_nil
    end
  end

  describe '.all' do
    it 'returns all registered models' do
      models = described_class.all
      expect(models).to be_an(Array)
      expect(models).not_to be_empty
      expect(models).to all(be_a(RailsAiFront::Models::ModelConfig))
    end
  end

  describe '.small_models' do
    it 'returns only small models' do
      models = described_class.small_models
      expect(models).to all(be_small)
    end
  end

  describe '.large_models' do
    it 'returns only large models' do
      models = described_class.large_models
      expect(models).to all(be_large)
    end
  end
end
