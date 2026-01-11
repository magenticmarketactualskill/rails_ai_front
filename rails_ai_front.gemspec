require_relative "lib/rails_ai_front/version"

Gem::Specification.new do |spec|
  spec.name        = "rails_ai_front"
  spec.version     = RailsAiFront::VERSION
  spec.authors     = ["Rails AI Front Team"]
  spec.email       = ["team@railsaifront.dev"]
  spec.homepage    = "https://github.com/activedataflow/rails_ai_front"
  spec.summary     = "Browser-based LLM capabilities for Rails applications"
  spec.description = "A Ruby gem that provides browser-based Large Language Model capabilities with WebSocket channels for bidirectional task execution between Rails servers and client browsers. Eliminates AI server costs by leveraging WebGPU and WebAssembly."
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.3.6"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/activedataflow/rails_ai_front"
  spec.metadata["changelog_uri"] = "https://github.com/activedataflow/rails_ai_front/blob/main/CHANGELOG.md"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.bindir = "bin"
  spec.executables = ["rails_ai_front"]

  # Rails dependencies
  spec.add_dependency "rails", ">= 7.0"
  spec.add_dependency "actioncable", ">= 7.0"
  
  # Functional programming dependencies
  spec.add_dependency "dry-monads", "~> 1.6"
  spec.add_dependency "dry-effects", "~> 0.4"
  
  # Development dependencies
  spec.add_development_dependency "rspec", "~> 3.12"
  spec.add_development_dependency "rspec-rails", "~> 6.0"
  spec.add_development_dependency "cucumber", "~> 9.0"
  spec.add_development_dependency "cucumber-rails", "~> 2.6"
  spec.add_development_dependency "capybara", "~> 3.39"
  spec.add_development_dependency "selenium-webdriver", "~> 4.15"
  spec.add_development_dependency "webdrivers", "~> 5.3"
  spec.add_development_dependency "database_cleaner-active_record", "~> 2.1"
  spec.add_development_dependency "factory_bot_rails", "~> 6.2"
  spec.add_development_dependency "faker", "~> 3.2"
  spec.add_development_dependency "rubocop", "~> 1.57"
  spec.add_development_dependency "rubocop-rails", "~> 2.22"
  spec.add_development_dependency "rubocop-rspec", "~> 2.25"
end
