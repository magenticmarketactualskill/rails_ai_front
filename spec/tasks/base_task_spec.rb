require 'spec_helper'

RSpec.describe RailsAiFront::Tasks::BaseTask do
  let(:task) { described_class.new }
  let(:stage1) { RailsAiFront::Stages::BaseStage.new('stage1') }
  let(:stage2) { RailsAiFront::Stages::BaseStage.new('stage2') }
  let(:stage3) { RailsAiFront::Stages::BaseStage.new('stage3') }

  describe '#initialize' do
    it 'generates a unique ID' do
      expect(task.id).to be_a(String)
      expect(task.id.length).to be > 0
    end

    it 'initializes with empty stages array' do
      expect(task.stages).to eq([])
    end

    it 'initializes with pending status' do
      expect(task.status).to eq(:pending)
    end
  end

  describe '#add_stage' do
    it 'adds a stage to the task' do
      task.add_stage(stage1)
      expect(task.stages).to include(stage1)
    end

    it 'returns self for chaining' do
      result = task.add_stage(stage1)
      expect(result).to eq(task)
    end

    it 'allows chaining multiple stages' do
      task.add_stage(stage1).add_stage(stage2).add_stage(stage3)
      expect(task.stages.length).to eq(3)
    end

    it 'raises error if stage is not a BaseStage' do
      expect { task.add_stage("not a stage") }.to raise_error(ArgumentError)
    end
  end

  describe '#run' do
    before do
      task.add_stage(stage1).add_stage(stage2).add_stage(stage3)
    end

    it 'executes all stages sequentially' do
      result = task.run
      
      expect(result).to be_success
      expect(stage1.performed?).to be true
      expect(stage2.performed?).to be true
      expect(stage3.performed?).to be true
    end

    it 'sets status to running during execution' do
      allow(stage1).to receive(:execute) do
        expect(task.status).to eq(:running)
        Dry::Monads::Success(data: 'test')
      end
      
      task.run
    end

    it 'sets status to completed after successful execution' do
      task.run
      expect(task.status).to eq(:completed)
    end

    it 'sets started_at and completed_at timestamps' do
      task.run
      
      expect(task.started_at).to be_a(Time)
      expect(task.completed_at).to be_a(Time)
      expect(task.completed_at).to be >= task.started_at
    end

    it 'stops execution on first failure' do
      allow(stage2).to receive(:execute).and_return(
        Dry::Monads::Failure(error: 'Stage 2 failed')
      )
      
      result = task.run
      
      expect(result).to be_failure
      expect(stage1.performed?).to be true
      expect(stage2.performed?).to be true
      expect(stage3.performed?).to be false
    end

    it 'sets status to failed after failure' do
      allow(stage2).to receive(:execute).and_return(
        Dry::Monads::Failure(error: 'Stage 2 failed')
      )
      
      task.run
      expect(task.status).to eq(:failed)
    end

    it 'merges stage results into context' do
      allow(stage1).to receive(:execute).and_return(
        Dry::Monads::Success(key1: 'value1')
      )
      allow(stage2).to receive(:execute).and_return(
        Dry::Monads::Success(key2: 'value2')
      )
      
      task.run
      
      expect(task.context[:key1]).to eq('value1')
      expect(task.context[:key2]).to eq('value2')
    end
  end

  describe '#all_successful?' do
    before do
      task.add_stage(stage1).add_stage(stage2)
    end

    it 'returns true when all stages succeeded' do
      task.run
      expect(task.all_successful?).to be true
    end

    it 'returns false when any stage failed' do
      allow(stage2).to receive(:execute).and_return(
        Dry::Monads::Failure(error: 'Failed')
      )
      task.run
      expect(task.all_successful?).to be false
    end
  end

  describe '#any_failed?' do
    before do
      task.add_stage(stage1).add_stage(stage2)
    end

    it 'returns false when all stages succeeded' do
      task.run
      expect(task.any_failed?).to be false
    end

    it 'returns true when any stage failed' do
      allow(stage2).to receive(:execute).and_return(
        Dry::Monads::Failure(error: 'Failed')
      )
      task.run
      expect(task.any_failed?).to be true
    end
  end

  describe '#successful_results' do
    before do
      task.add_stage(stage1).add_stage(stage2)
    end

    it 'returns array of successful results' do
      task.run
      results = task.successful_results
      
      expect(results.length).to eq(2)
      expect(results).to all(be_a(Hash))
    end
  end

  describe '#failed_results' do
    before do
      task.add_stage(stage1).add_stage(stage2)
    end

    it 'returns empty array when all succeeded' do
      task.run
      expect(task.failed_results).to be_empty
    end

    it 'returns array of failed results when stages fail' do
      allow(stage2).to receive(:execute).and_return(
        Dry::Monads::Failure(error: 'Failed')
      )
      task.run
      
      results = task.failed_results
      expect(results.length).to eq(1)
    end
  end

  describe '#duration' do
    before do
      task.add_stage(stage1)
    end

    it 'returns nil before execution' do
      expect(task.duration).to be_nil
    end

    it 'returns duration after execution' do
      task.run
      expect(task.duration).to be_a(Numeric)
      expect(task.duration).to be >= 0
    end
  end

  describe '#metadata' do
    before do
      task.add_stage(stage1).add_stage(stage2)
      task.run
    end

    it 'returns task metadata' do
      metadata = task.metadata
      
      expect(metadata[:id]).to eq(task.id)
      expect(metadata[:status]).to eq(:completed)
      expect(metadata[:stages_count]).to eq(2)
      expect(metadata[:successful_stages]).to eq(2)
      expect(metadata[:failed_stages]).to eq(0)
      expect(metadata[:duration]).to be_a(Numeric)
      expect(metadata[:stages]).to be_an(Array)
    end
  end

  describe '#to_h' do
    before do
      task.add_stage(stage1)
    end

    it 'serializes task to hash' do
      hash = task.to_h
      
      expect(hash[:task_id]).to eq(task.id)
      expect(hash[:task_type]).to be_a(String)
      expect(hash[:stages]).to be_an(Array)
      expect(hash[:context]).to be_a(Hash)
      expect(hash[:metadata]).to be_a(Hash)
    end
  end
end
