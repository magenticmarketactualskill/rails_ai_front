module RailsAiFront
  module Tasks
    class AnalysisTask < BaseTask
      ANALYSIS_TYPES = %i[summarize sentiment classify extract_keywords].freeze

      def initialize(text:, analysis_type:, model: :small, **options)
        super(options)

        unless ANALYSIS_TYPES.include?(analysis_type)
          raise ArgumentError, "Invalid analysis type: #{analysis_type}. Must be one of #{ANALYSIS_TYPES.join(', ')}"
        end

        @text = text
        @analysis_type = analysis_type

        # Determine model name
        model_name = resolve_model_name(model)

        # Build analysis prompt
        prompt = build_analysis_prompt(text, analysis_type)

        # Build task context
        @context = {
          text: text,
          analysis_type: analysis_type,
          prompt: prompt,
          input: prompt,
          model_type: model,
          model_name: model_name
        }.merge(options[:context] || {})

        # Add stages for analysis pipeline
        add_stage(Stages::ModelLoadingStage.new(model_name))
        add_stage(Stages::PreprocessingStage.new(options[:preprocessing] || {}))
        add_stage(Stages::InferenceStage.new(options[:inference] || {}))
        add_stage(Stages::PostprocessingStage.new(options[:postprocessing] || {}))
      end

      def text
        @text
      end

      def analysis_type
        @analysis_type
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
          raise ArgumentError, "Invalid model type: #{model}"
        end
      end

      def build_analysis_prompt(text, type)
        case type
        when :summarize
          "Please provide a concise summary of the following text:\n\n#{text}\n\nSummary:"
        when :sentiment
          "Analyze the sentiment of the following text and respond with either 'positive', 'negative', or 'neutral':\n\n#{text}\n\nSentiment:"
        when :classify
          "Classify the following text into appropriate categories:\n\n#{text}\n\nCategories:"
        when :extract_keywords
          "Extract the main keywords and key phrases from the following text:\n\n#{text}\n\nKeywords:"
        else
          "Analyze the following text:\n\n#{text}\n\nAnalysis:"
        end
      end
    end
  end
end
