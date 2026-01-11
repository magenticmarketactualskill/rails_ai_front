module RailsAiFront
  class Configuration
    attr_accessor :default_small_model,
                  :default_large_model,
                  :enable_server_to_client,
                  :enable_client_to_server,
                  :max_concurrent_tasks,
                  :task_timeout,
                  :model_cache_enabled,
                  :webgpu_enabled,
                  :wasm_fallback_enabled,
                  :logger

    def initialize
      @default_small_model = "Xenova/Phi-3-mini-4k-instruct-q4"
      @default_large_model = "Xenova/Llama-3.2-1B-Instruct-q4f16"
      @enable_server_to_client = true
      @enable_client_to_server = true
      @max_concurrent_tasks = 5
      @task_timeout = 300 # 5 minutes
      @model_cache_enabled = true
      @webgpu_enabled = true
      @wasm_fallback_enabled = true
      @logger = Rails.logger if defined?(Rails)
    end

    def validate!
      raise ConfigurationError, "default_small_model cannot be nil" if default_small_model.nil?
      raise ConfigurationError, "default_large_model cannot be nil" if default_large_model.nil?
      raise ConfigurationError, "max_concurrent_tasks must be positive" if max_concurrent_tasks <= 0
      raise ConfigurationError, "task_timeout must be positive" if task_timeout <= 0
    end
  end
end
