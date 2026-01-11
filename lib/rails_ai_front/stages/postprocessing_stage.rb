module RailsAiFront
  module Stages
    class PostprocessingStage < BaseStage
      def initialize(options = {})
        super("postprocessing", options)
      end

      private

      def perform_work(context)
        log("Postprocessing inference results")

        inference_result = context[:inference_result] || context[:raw_output]

        unless inference_result
          return Failure(
            error: "No inference result provided for postprocessing",
            stage: name
          )
        end

        # Extract text from inference result
        output_text = extract_text(inference_result)

        # Apply postprocessing transformations
        processed_output = apply_postprocessing(output_text)

        # Calculate metadata
        metadata = calculate_metadata(output_text, processed_output, context)

        Success(
          stage: name,
          raw_output: inference_result,
          output_text: output_text,
          processed_output: processed_output,
          metadata: metadata
        )
      end

      def preconditions_met?(context)
        context[:inference_result].present? || context[:raw_output].present?
      end

      def extract_text(result)
        case result
        when String
          result
        when Hash
          result[:text] || result["text"] || result[:generated_text] || result["generated_text"] || result.to_s
        when Array
          result.first.is_a?(Hash) ? extract_text(result.first) : result.join(" ")
        else
          result.to_s
        end
      end

      def apply_postprocessing(text)
        output = text.strip

        # Apply optional transformations
        if @options[:remove_prompt]
          output = remove_prompt_from_output(output, @options[:original_prompt])
        end

        if @options[:max_output_length]
          output = output[0...@options[:max_output_length]]
        end

        if @options[:format] == :json
          output = format_as_json(output)
        end

        output
      end

      def remove_prompt_from_output(output, prompt)
        return output unless prompt
        output.sub(/^#{Regexp.escape(prompt)}\s*/, "")
      end

      def format_as_json(output)
        # Attempt to extract JSON from output
        json_match = output.match(/\{.*\}/m) || output.match(/\[.*\]/m)
        json_match ? json_match[0] : output
      end

      def calculate_metadata(raw_output, processed_output, context)
        {
          raw_length: raw_output.length,
          processed_length: processed_output.length,
          word_count: processed_output.split.length,
          character_count: processed_output.length,
          processing_applied: raw_output != processed_output
        }
      end
    end
  end
end
