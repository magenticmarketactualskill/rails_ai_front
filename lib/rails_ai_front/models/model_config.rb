module RailsAiFront
  module Models
    class ModelConfig
      attr_reader :name, :model_id, :size, :parameters, :quantization,
                  :context_length, :capabilities, :estimated_size_mb, :description

      def initialize(name, config = {})
        @name = name.to_s
        @model_id = config[:model_id] || name
        @size = config[:size] || :small
        @parameters = config[:parameters]
        @quantization = config[:quantization]
        @context_length = config[:context_length] || 2048
        @capabilities = config[:capabilities] || []
        @estimated_size_mb = config[:estimated_size_mb] || 1000
        @description = config[:description] || ""
      end

      def small?
        size == :small
      end

      def large?
        size == :large
      end

      def supports?(capability)
        capabilities.include?(capability)
      end

      def to_h
        {
          name: name,
          model_id: model_id,
          size: size,
          parameters: parameters,
          quantization: quantization,
          context_length: context_length,
          capabilities: capabilities,
          estimated_size_mb: estimated_size_mb,
          description: description
        }
      end

      def to_json(*args)
        to_h.to_json(*args)
      end
    end
  end
end
