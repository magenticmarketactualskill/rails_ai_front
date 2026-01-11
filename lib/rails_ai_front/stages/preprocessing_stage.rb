module RailsAiFront
  module Stages
    class PreprocessingStage < BaseStage
      def initialize(options = {})
        super("preprocessing", options)
      end

      private

      def perform_work(context)
        log("Preprocessing input data")

        input = context[:input] || context[:prompt]
        
        unless input
          return Failure(
            error: "No input data provided for preprocessing",
            stage: name
          )
        end

        # Sanitize and prepare input
        processed_input = sanitize_input(input)
        
        # Apply any preprocessing options
        if @options[:max_length]
          processed_input = truncate_input(processed_input, @options[:max_length])
        end

        if @options[:template]
          processed_input = apply_template(processed_input, @options[:template])
        end

        Success(
          stage: name,
          original_input: input,
          processed_input: processed_input,
          preprocessing_applied: true
        )
      end

      def preconditions_met?(context)
        context[:input].present? || context[:prompt].present?
      end

      def sanitize_input(input)
        # Remove potentially harmful content
        input.to_s.strip
      end

      def truncate_input(input, max_length)
        return input if input.length <= max_length
        "#{input[0...max_length]}..."
      end

      def apply_template(input, template)
        template.gsub("{{input}}", input)
      end
    end
  end
end
