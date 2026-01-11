module RailsAiFront
  module Tasks
    class InferenceTask < BaseTask
      def initialize(prompt:, model: :small, **options)
        super(options)

        @prompt = prompt
        @model_type = model

        # Determine model name
        model_name = resolve_model_name(model)

        # Build task context
        @context = {
          prompt: prompt,
          input: prompt,
          model_type: model,
          model_name: model_name
        }.merge(options[:context] || {})

        # Add stages for inference pipeline
        add_stage(Stages::ModelLoadingStage.new(model_name))
        add_stage(Stages::PreprocessingStage.new(options[:preprocessing] || {}))
        add_stage(Stages::InferenceStage.new(options[:inference] || {}))
        add_stage(Stages::PostprocessingStage.new(options[:postprocessing] || {}))
      end

      def prompt
        @prompt
      end

      def model_type
        @model_type
      end

      private

      def resolve_model_name(model)
        case model
        when :small
          RailsAiFront.configuration.default_small_model
        when :large
          RailsAiFront.configuration.default_large_model
        when String
          model
        else
          raise ArgumentError, "Invalid model type: #{model}. Use :small, :large, or a model name string"
        end
      end
    end
  end
end
