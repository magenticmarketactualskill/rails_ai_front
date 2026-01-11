module RailsAiFront
  module Tasks
    class BaseTask
      include Dry::Monads[:result]
      include RailsAiFront::Result

      attr_reader :id, :stages, :context, :started_at, :completed_at, :status

      def initialize(options = {})
        @id = SecureRandom.uuid
        @stages = []
        @context = options[:context] || {}
        @options = options
        @started_at = nil
        @completed_at = nil
        @status = :pending
      end

      # Add a stage to the task
      def add_stage(stage)
        raise ArgumentError, "Stage must be a BaseStage" unless stage.is_a?(Stages::BaseStage)
        @stages << stage
        self
      end

      # Run all stages sequentially
      def run
        @started_at = Time.current
        @status = :running

        log("Starting task execution with #{@stages.length} stages")

        result = execute_stages

        @completed_at = Time.current
        @status = result.success? ? :completed : :failed

        log("Task execution #{@status} in #{duration} seconds")

        result
      end

      # Run stages with conditional logic
      def run_conditional
        @started_at = Time.current
        @status = :running

        log("Starting conditional task execution with #{@stages.length} stages")

        result = execute_stages_conditional

        @completed_at = Time.current
        @status = result.success? ? :completed : :failed

        log("Conditional task execution #{@status} in #{duration} seconds")

        result
      end

      # Check if all stages were successful
      def all_successful?
        @stages.all?(&:success?)
      end

      # Check if any stage failed
      def any_failed?
        @stages.any?(&:failure?)
      end

      # Get all successful results
      def successful_results
        @stages.select(&:success?).map(&:value)
      end

      # Get all failed results
      def failed_results
        @stages.select(&:failure?).map(&:error)
      end

      # Get task duration in seconds
      def duration
        return nil unless started_at && completed_at
        completed_at - started_at
      end

      # Get task metadata
      def metadata
        {
          id: id,
          status: status,
          stages_count: @stages.length,
          successful_stages: @stages.count(&:success?),
          failed_stages: @stages.count(&:failure?),
          duration: duration,
          started_at: started_at,
          completed_at: completed_at,
          stages: @stages.map(&:metadata)
        }
      end

      # Serialize task for transmission over WebSocket
      def to_h
        {
          task_id: id,
          task_type: self.class.name.demodulize.underscore,
          stages: @stages.map { |s| stage_to_h(s) },
          context: @context,
          options: @options,
          metadata: metadata
        }
      end

      private

      def execute_stages
        @stages.each_with_index do |stage, index|
          log("Executing stage #{index + 1}/#{@stages.length}: #{stage.name}")

          result = stage.execute(@context)

          if result.success?
            # Merge stage results into context for next stage
            @context.merge!(result.value!)
          else
            # Stop execution on first failure
            return Failure(
              error: "Stage '#{stage.name}' failed",
              stage: stage.name,
              stage_error: result.failure,
              completed_stages: @stages[0...index].map(&:metadata),
              failed_stage: stage.metadata
            )
          end
        end

        Success(
          task_id: id,
          completed: true,
          stages_executed: @stages.length,
          final_context: @context,
          stages_metadata: @stages.map(&:metadata)
        )
      end

      def execute_stages_conditional
        current_index = 0

        while current_index < @stages.length
          stage = @stages[current_index]
          log("Executing stage #{current_index + 1}/#{@stages.length}: #{stage.name}")

          result = stage.execute(@context)

          if result.success?
            @context.merge!(result.value!)
          end

          # Determine next stage based on result
          next_index = determine_next_stage(result, current_index)

          break if next_index.nil? || next_index >= @stages.length

          current_index = next_index
        end

        if any_failed?
          Failure(
            error: "Task completed with failures",
            failed_stages: failed_results,
            successful_stages: successful_results
          )
        else
          Success(
            task_id: id,
            completed: true,
            stages_executed: @stages.count(&:performed?),
            final_context: @context
          )
        end
      end

      # Override in subclasses for custom conditional logic
      def determine_next_stage(result, current_index)
        result.success? ? current_index + 1 : nil
      end

      def stage_to_h(stage)
        {
          name: stage.name,
          class: stage.class.name,
          options: stage.instance_variable_get(:@options)
        }
      end

      def log(message, level: :info)
        logger = RailsAiFront.configuration.logger
        return unless logger

        logger.public_send(level, "[#{self.class.name}] #{message}")
      end
    end
  end
end
