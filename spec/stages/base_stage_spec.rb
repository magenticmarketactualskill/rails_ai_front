require 'spec_helper'

RSpec.describe RailsAiFront::Stages::BaseStage do
  let(:stage) { described_class.new('test_stage') }
  let(:context) { { input: 'test input' } }

  describe '#initialize' do
    it 'sets the stage name' do
      expect(stage.name).to eq('test_stage')
    end

    it 'initializes with nil result' do
      expect(stage.result).to be_nil
    end
  end

  describe '#execute' do
    it 'executes the stage and returns a Success result' do
      result = stage.execute(context)
      
      expect(result).to be_success
      expect(stage.performed?).to be true
      expect(stage.success?).to be true
      expect(stage.failure?).to be false
    end

    it 'sets started_at and completed_at timestamps' do
      stage.execute(context)
      
      expect(stage.started_at).to be_a(Time)
      expect(stage.completed_at).to be_a(Time)
      expect(stage.completed_at).to be >= stage.started_at
    end

    it 'does not re-execute if already performed' do
      first_result = stage.execute(context)
      second_result = stage.execute(context)
      
      expect(second_result).to eq(first_result)
    end

    it 'captures exceptions and returns Failure' do
      allow(stage).to receive(:perform_work).and_raise(StandardError.new('Test error'))
      
      result = stage.execute(context)
      
      expect(result).to be_failure
      expect(stage.failure?).to be true
      expect(stage.error[:error]).to eq('Test error')
    end

    context 'when preconditions are not met' do
      before do
        allow(stage).to receive(:preconditions_met?).and_return(false)
      end

      it 'returns Failure without executing work' do
        result = stage.execute(context)
        
        expect(result).to be_failure
        expect(stage.error[:preconditions_failed]).to be true
      end
    end
  end

  describe '#performed?' do
    it 'returns false initially' do
      expect(stage.performed?).to be false
    end

    it 'returns true after execution' do
      stage.execute(context)
      expect(stage.performed?).to be true
    end
  end

  describe '#success?' do
    it 'returns false initially' do
      expect(stage.success?).to be false
    end

    it 'returns true after successful execution' do
      stage.execute(context)
      expect(stage.success?).to be true
    end
  end

  describe '#failure?' do
    it 'returns false initially' do
      expect(stage.failure?).to be false
    end

    it 'returns true after failed execution' do
      allow(stage).to receive(:perform_work).and_raise(StandardError.new('Test error'))
      stage.execute(context)
      expect(stage.failure?).to be true
    end
  end

  describe '#value' do
    it 'returns nil initially' do
      expect(stage.value).to be_nil
    end

    it 'returns the success value after execution' do
      stage.execute(context)
      expect(stage.value).to include(stage: 'test_stage')
    end
  end

  describe '#error' do
    it 'returns nil initially' do
      expect(stage.error).to be_nil
    end

    it 'returns the error after failed execution' do
      allow(stage).to receive(:perform_work).and_raise(StandardError.new('Test error'))
      stage.execute(context)
      expect(stage.error[:error]).to eq('Test error')
    end
  end

  describe '#duration' do
    it 'returns nil initially' do
      expect(stage.duration).to be_nil
    end

    it 'returns the execution duration after completion' do
      stage.execute(context)
      expect(stage.duration).to be_a(Numeric)
      expect(stage.duration).to be >= 0
    end
  end

  describe '#reset!' do
    it 'resets the stage to initial state' do
      stage.execute(context)
      stage.reset!
      
      expect(stage.result).to be_nil
      expect(stage.started_at).to be_nil
      expect(stage.completed_at).to be_nil
      expect(stage.performed?).to be false
    end
  end

  describe '#metadata' do
    it 'returns stage metadata' do
      stage.execute(context)
      metadata = stage.metadata
      
      expect(metadata[:name]).to eq('test_stage')
      expect(metadata[:performed]).to be true
      expect(metadata[:success]).to be true
      expect(metadata[:failure]).to be false
      expect(metadata[:duration]).to be_a(Numeric)
    end
  end
end
