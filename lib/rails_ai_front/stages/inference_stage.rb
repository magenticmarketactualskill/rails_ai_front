module RailsAiFront
  module Stages
    class InferenceStage < BaseStage
      def initialize(options = {})
        super("inference", options)
      end

      private

      def perform_work(context)
        log("Preparing inference configuration")

        processed_input = context[:processed_input] || context[:input] || context[:prompt]
        model_config = context[:model_config]

        unless processed_input
          return Failure(
            error: "No input provided for inference",
            stage: name
          )
        end

        unless model_config
          return Failure(
            error: "No model configuration provided for inference",
            stage: name
          )
        end

        # Prepare inference parameters
        inference_params = build_inference_params(processed_input, model_config)

        # In browser-based execution, this stage prepares the inference configuration
        # The actual inference happens in the JavaScript client using transformers.js
        Success(
          stage: name,
          inference_params: inference_params,
          ready_for_execution: true,
          message: "Inference configuration prepared"
        )
      end

      def preconditions_met?(context)
        (context[:processed_input].present? || context[:input].present? || context[:prompt].present?) &&
          context[:model_config].present?
      end

      def build_inference_params(input, model_config)
        {
          prompt: input,
          model: model_config[:model_id] || model_config[:name],
          max_tokens: @options[:max_tokens] || 512,
          temperature: @options[:temperature] || 0.7,
          top_p: @options[:top_p] || 0.9,
          top_k: @options[:top_k] || 50,
          repetition_penalty: @options[:repetition_penalty] || 1.1,
          do_sample: @options[:do_sample] || true
        }
      end
    end
  end
end
