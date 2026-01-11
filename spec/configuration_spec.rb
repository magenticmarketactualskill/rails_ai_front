require 'spec_helper'

RSpec.describe RailsAiFront::Configuration do
  let(:config) { described_class.new }

  describe '#initialize' do
    it 'sets default values' do
      expect(config.default_small_model).to eq("Xenova/Phi-3-mini-4k-instruct-q4")
      expect(config.default_large_model).to eq("Xenova/Llama-3.2-1B-Instruct-q4f16")
      expect(config.enable_server_to_client).to be true
      expect(config.enable_client_to_server).to be true
      expect(config.max_concurrent_tasks).to eq(5)
      expect(config.task_timeout).to eq(300)
      expect(config.model_cache_enabled).to be true
      expect(config.webgpu_enabled).to be true
      expect(config.wasm_fallback_enabled).to be true
    end
  end

  describe '#validate!' do
    it 'passes with valid configuration' do
      expect { config.validate! }.not_to raise_error
    end

    it 'raises error when default_small_model is nil' do
      config.default_small_model = nil
      expect { config.validate! }.to raise_error(RailsAiFront::ConfigurationError, /default_small_model/)
    end

    it 'raises error when default_large_model is nil' do
      config.default_large_model = nil
      expect { config.validate! }.to raise_error(RailsAiFront::ConfigurationError, /default_large_model/)
    end

    it 'raises error when max_concurrent_tasks is not positive' do
      config.max_concurrent_tasks = 0
      expect { config.validate! }.to raise_error(RailsAiFront::ConfigurationError, /max_concurrent_tasks/)
    end

    it 'raises error when task_timeout is not positive' do
      config.task_timeout = -1
      expect { config.validate! }.to raise_error(RailsAiFront::ConfigurationError, /task_timeout/)
    end
  end
end
