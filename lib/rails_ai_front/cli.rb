require 'rails_ai_front/cli/commands/status'
require 'rails_ai_front/cli/commands/models'
require 'rails_ai_front/cli/commands/validate'

module RailsAiFront
  class CLI
    COMMANDS = {
      'status' => Commands::Status,
      'models' => Commands::Models,
      'validate' => Commands::Validate
    }.freeze

    def self.start(args)
      command_name = args.shift || 'help'
      
      if command_name == 'help' || command_name == '--help' || command_name == '-h'
        print_help
        return
      end

      if command_name == 'version' || command_name == '--version' || command_name == '-v'
        puts "RailsAiFront version #{RailsAiFront::VERSION}"
        return
      end

      command_class = COMMANDS[command_name]
      
      unless command_class
        puts "Unknown command: #{command_name}"
        puts "Run 'rails_ai_front help' for usage information"
        exit 1
      end

      command = command_class.new
      command.execute(args)
    rescue StandardError => e
      puts "Error: #{e.message}"
      puts e.backtrace if ENV['DEBUG']
      exit 1
    end

    def self.print_help
      puts <<~HELP
        RailsAiFront - Browser-based LLM for Rails applications
        
        Usage:
          rails_ai_front <command> [options]
        
        Commands:
          status      Show gem status and configuration
          models      List available models
          validate    Validate configuration
          version     Show gem version
          help        Show this help message
        
        Options:
          -h, --help     Show help
          -v, --version  Show version
        
        Examples:
          rails_ai_front status
          rails_ai_front models
          rails_ai_front validate
        
        For more information, visit: https://github.com/activedataflow/rails_ai_front
      HELP
    end
  end
end
