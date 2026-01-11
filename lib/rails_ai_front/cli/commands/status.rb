module RailsAiFront
  class CLI
    module Commands
      class Status
        def execute(args)
          puts "RailsAiFront Status"
          puts "=" * 50
          puts
          
          puts "Version: #{RailsAiFront::VERSION}"
          puts "Ruby Version: #{RUBY_VERSION}"
          puts
          
          config = RailsAiFront.configuration
          
          puts "Configuration:"
          puts "  Default Small Model: #{config.default_small_model}"
          puts "  Default Large Model: #{config.default_large_model}"
          puts "  Server-to-Client: #{config.enable_server_to_client ? 'Enabled' : 'Disabled'}"
          puts "  Client-to-Server: #{config.enable_client_to_server ? 'Enabled' : 'Disabled'}"
          puts "  Max Concurrent Tasks: #{config.max_concurrent_tasks}"
          puts "  Task Timeout: #{config.task_timeout}s"
          puts "  Model Cache: #{config.model_cache_enabled ? 'Enabled' : 'Disabled'}"
          puts "  WebGPU: #{config.webgpu_enabled ? 'Enabled' : 'Disabled'}"
          puts "  WASM Fallback: #{config.wasm_fallback_enabled ? 'Enabled' : 'Disabled'}"
          puts
          
          puts "Available Models: #{RailsAiFront::Models::ModelRegistry.all.count}"
          puts "  Small Models: #{RailsAiFront::Models::ModelRegistry.small_models.count}"
          puts "  Large Models: #{RailsAiFront::Models::ModelRegistry.large_models.count}"
          puts
          
          puts "Status: ✓ Ready"
        end
      end
    end
  end
end
