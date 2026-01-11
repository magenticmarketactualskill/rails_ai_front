module RailsAiFront
  module Stages
    class BaseStage
      include Dry::Monads[:result]
      include RailsAiFront::Result

      attr_reader :name, :result, :started_at, :completed_at

      def initialize(name, options = {})
        @name = name
        @options = options
        @result = nil
        @started_at = nil
        @completed_at = nil
      end

      # Execute the stage
      def execute(context = {})
        return result if performed?

        @started_at = Time.current

        @result = if preconditions_met?(context)
                    perform_work(context)
                  else
                    Failure(
                      error: "Preconditions not met for stage: #{name}",
                      stage: name,
                      preconditions_failed: true
                    )
                  end

        @completed_at = Time.current
        @result
      rescue StandardError => e
        @completed_at = Time.current
        @result = Failure(
          error: e.message,
          stage: name,
          exception_class: e.class.name,
          backtrace: e.backtrace.first(10)
        )
      end

      # Check if stage has been performed
      def performed?
        !@result.nil?
      end

      # Check if stage was successful
      def success?
        performed? && @result.success?
      end

      # Check if stage failed
      def failure?
        performed? && @result.failure?
      end

      # Get the success value
      def value
        return nil unless success?
        @result.value!
      end

      # Get the failure error
      def error
        return nil unless failure?
        @result.failure
      end

      # Get execution duration in seconds
      def duration
        return nil unless started_at && completed_at
        completed_at - started_at
      end

      # Reset the stage to initial state
      def reset!
        @result = nil
        @started_at = nil
        @completed_at = nil
      end

      # Get stage metadata
      def metadata
        {
          name: name,
          performed: performed?,
          success: success?,
          failure: failure?,
          duration: duration,
          started_at: started_at,
          completed_at: completed_at
        }
      end

      private

      # Override in subclasses to implement stage logic
      def perform_work(context)
        Success(data: "completed", stage: name)
      end

      # Override in subclasses to check preconditions
      def preconditions_met?(context)
        true
      end

      def log(message, level: :info)
        logger = RailsAiFront.configuration.logger
        return unless logger

        logger.public_send(level, "[#{self.class.name}] #{message}")
      end
    end
  end
end
