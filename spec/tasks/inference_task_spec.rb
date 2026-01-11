require 'spec_helper'

RSpec.describe RailsAiFront::Tasks::InferenceTask do
  let(:prompt) { "What is the capital of France?" }

  describe '#initialize' do
    it 'creates task with prompt' do
      task = described_class.new(prompt: prompt)
      expect(task.prompt).to eq(prompt)
    end

    it 'defaults to small model' do
      task = described_class.new(prompt: prompt)
      expect(task.model_type).to eq(:small)
      expect(task.context[:model_name]).to eq(RailsAiFront.configuration.default_small_model)
    end

    it 'accepts large model option' do
      task = described_class.new(prompt: prompt, model: :large)
      expect(task.model_type).to eq(:large)
      expect(task.context[:model_name]).to eq(RailsAiFront.configuration.default_large_model)
    end

    it 'accepts custom model name' do
      custom_model = "Xenova/gpt2"
      task = described_class.new(prompt: prompt, model: custom_model)
      expect(task.context[:model_name]).to eq(custom_model)
    end

    it 'adds all required stages' do
      task = described_class.new(prompt: prompt)
      stage_names = task.stages.map(&:name)
      
      expect(stage_names).to include('model_loading')
      expect(stage_names).to include('preprocessing')
      expect(stage_names).to include('inference')
      expect(stage_names).to include('postprocessing')
    end

    it 'raises error for invalid model type' do
      expect {
        described_class.new(prompt: prompt, model: :invalid)
      }.to raise_error(ArgumentError, /Invalid model type/)
    end
  end

  describe '#run' do
    let(:task) { described_class.new(prompt: prompt) }

    it 'executes all stages' do
      result = task.run
      
      expect(result).to be_success
      expect(task.stages.all?(&:performed?)).to be true
    end

    it 'includes prompt in context' do
      task.run
      expect(task.context[:prompt]).to eq(prompt)
      expect(task.context[:input]).to eq(prompt)
    end
  end
end
