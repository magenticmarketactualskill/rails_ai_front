require 'bundler/setup'
require 'rails_ai_front'
require 'rspec/expectations'

# Reset configuration before each scenario
Before do
  RailsAiFront.reset_configuration!
end
