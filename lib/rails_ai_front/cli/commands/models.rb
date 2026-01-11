module RailsAiFront
  class CLI
    module Commands
      class Models
        def execute(args)
          puts "Available Models"
          puts "=" * 80
          puts
          
          models = RailsAiFront::Models::ModelRegistry.all
          
          models.each do |model|
            puts "#{model.name}"
            puts "  Model ID: #{model.model_id}"
            puts "  Size: #{model.size}"
            puts "  Parameters: #{model.parameters}"
            puts "  Quantization: #{model.quantization}"
            puts "  Context Length: #{model.context_length}"
            puts "  Estimated Size: #{model.estimated_size_mb}MB"
            puts "  Capabilities: #{model.capabilities.join(', ')}"
            puts "  Description: #{model.description}"
            puts
          end
          
          puts "Total: #{models.count} models"
        end
      end
    end
  end
end
