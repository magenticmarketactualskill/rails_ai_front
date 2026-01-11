module RailsAiFront
  class Engine < ::Rails::Engine
    isolate_namespace RailsAiFront

    config.generators do |g|
      g.test_framework :rspec
      g.fixture_replacement :factory_bot
      g.factory_bot dir: "spec/factories"
    end

    initializer "rails_ai_front.assets" do |app|
      app.config.assets.paths << root.join("app/assets/javascripts")
      app.config.assets.precompile += %w[rails_ai_front.js]
    end

    initializer "rails_ai_front.action_cable" do
      ActiveSupport.on_load(:action_cable) do
        require "rails_ai_front/channels/base_channel"
        require "rails_ai_front/channels/server_to_client_channel"
        require "rails_ai_front/channels/client_to_server_channel"
      end
    end

    initializer "rails_ai_front.configuration" do
      config.after_initialize do
        RailsAiFront.configuration.validate!
      end
    end
  end
end
