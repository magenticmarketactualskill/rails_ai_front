module RailsAiFront
  class CLI
    module Commands
      class Validate
        def execute(args)
          puts "Validating RailsAiFront Configuration"
          puts "=" * 50
          puts
          
          config = RailsAiFront.configuration
          errors = []
          warnings = []
          
          # Validate configuration
          begin
            config.validate!
            puts "✓ Configuration is valid"
          rescue ConfigurationError => e
            errors << "Configuration error: #{e.message}"
          end
          
          # Check model availability
          small_model = RailsAiFront::Models::ModelRegistry.find(config.default_small_model)
          if small_model
            puts "✓ Default small model found: #{config.default_small_model}"
          else
            warnings << "Default small model not found in registry: #{config.default_small_model}"
          end
          
          large_model = RailsAiFront::Models::ModelRegistry.find(config.default_large_model)
          if large_model
            puts "✓ Default large model found: #{config.default_large_model}"
          else
            warnings << "Default large model not found in registry: #{config.default_large_model}"
          end
          
          # Check channel configuration
          if config.enable_server_to_client || config.enable_client_to_server
            puts "✓ At least one channel is enabled"
          else
            warnings << "Both channels are disabled - no communication possible"
          end
          
          # Check performance settings
          if config.max_concurrent_tasks > 10
            warnings << "max_concurrent_tasks is set very high (#{config.max_concurrent_tasks})"
          end
          
          if config.task_timeout < 30
            warnings << "task_timeout is set very low (#{config.task_timeout}s)"
          end
          
          puts
          
          # Print warnings
          if warnings.any?
            puts "Warnings:"
            warnings.each do |warning|
              puts "  ⚠ #{warning}"
            end
            puts
          end
          
          # Print errors
          if errors.any?
            puts "Errors:"
            errors.each do |error|
              puts "  ✗ #{error}"
            end
            puts
            puts "Status: ✗ Invalid"
            exit 1
          else
            puts "Status: ✓ Valid"
          end
        end
      end
    end
  end
end
