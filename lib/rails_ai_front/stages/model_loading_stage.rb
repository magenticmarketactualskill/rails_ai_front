module RailsAiFront
  module Stages
    class ModelLoadingStage < BaseStage
      def initialize(model_name, options = {})
        super("model_loading", options)
        @model_name = model_name
      end

      private

      def perform_work(context)
        log("Loading model: #{@model_name}")

        model_config = RailsAiFront::Models::ModelRegistry.find(@model_name)
        
        unless model_config
          return Failure(
            error: "Model not found: #{@model_name}",
            stage: name,
            model_name: @model_name
          )
        end

        # In browser-based execution, this stage prepares the model configuration
        # The actual loading happens in the JavaScript client
        Success(
          stage: name,
          model_name: @model_name,
          model_config: model_config.to_h,
          message: "Model configuration prepared for loading"
        )
      end

      def preconditions_met?(context)
        @model_name.present?
      end
    end
  end
end
