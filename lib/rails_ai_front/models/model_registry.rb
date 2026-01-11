module RailsAiFront
  module Models
    class ModelRegistry
      @models = {}

      class << self
        def register(name, config)
          @models[name.to_s] = ModelConfig.new(name, config)
        end

        def find(name)
          @models[name.to_s]
        end

        def all
          @models.values
        end

        def small_models
          @models.values.select { |m| m.size == :small }
        end

        def large_models
          @models.values.select { |m| m.size == :large }
        end

        def reset!
          @models = {}
        end
      end

      # Register default models
      register("Xenova/Phi-3-mini-4k-instruct-q4", {
        model_id: "Xenova/Phi-3-mini-4k-instruct-q4",
        size: :small,
        parameters: "3.8B",
        quantization: "4-bit",
        context_length: 4096,
        capabilities: [:text_generation, :chat, :code],
        estimated_size_mb: 1900,
        description: "Microsoft Phi-3 Mini optimized for instruction following"
      })

      register("Xenova/Llama-3.2-1B-Instruct-q4f16", {
        model_id: "Xenova/Llama-3.2-1B-Instruct-q4f16",
        size: :large,
        parameters: "1B",
        quantization: "4-bit float16",
        context_length: 8192,
        capabilities: [:text_generation, :chat, :reasoning],
        estimated_size_mb: 2500,
        description: "Meta Llama 3.2 optimized for complex reasoning"
      })

      register("Xenova/gpt2", {
        model_id: "Xenova/gpt2",
        size: :small,
        parameters: "124M",
        quantization: "none",
        context_length: 1024,
        capabilities: [:text_generation],
        estimated_size_mb: 500,
        description: "GPT-2 base model for quick testing"
      })
    end
  end
end
