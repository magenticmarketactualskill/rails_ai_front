require "rails"
require "action_cable"
require "dry-monads"
require "dry-effects"

require "rails_ai_front/version"
require "rails_ai_front/configuration"
require "rails_ai_front/engine"

# Core components
require "rails_ai_front/result"
require "rails_ai_front/stages/base_stage"
require "rails_ai_front/stages/model_loading_stage"
require "rails_ai_front/stages/preprocessing_stage"
require "rails_ai_front/stages/inference_stage"
require "rails_ai_front/stages/postprocessing_stage"

require "rails_ai_front/tasks/base_task"
require "rails_ai_front/tasks/inference_task"
require "rails_ai_front/tasks/analysis_task"

require "rails_ai_front/models/model_registry"
require "rails_ai_front/models/model_config"

module RailsAiFront
  class Error < StandardError; end
  class ConfigurationError < Error; end
  class TaskError < Error; end
  class ChannelError < Error; end

  class << self
    attr_writer :configuration

    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end
