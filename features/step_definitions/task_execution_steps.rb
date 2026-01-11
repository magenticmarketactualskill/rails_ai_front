Given('I have a task') do
  @task = RailsAiFront::Tasks::BaseTask.new
end

Given('I add a stage named {string}') do |stage_name|
  stage = RailsAiFront::Stages::BaseStage.new(stage_name)
  @task.add_stage(stage)
end

Given('I add a failing stage named {string}') do |stage_name|
  stage = RailsAiFront::Stages::BaseStage.new(stage_name)
  
  # Make the stage fail
  allow(stage).to receive(:perform_work).and_return(
    Dry::Monads::Failure(error: "#{stage_name} failed")
  )
  
  @task.add_stage(stage)
end

Given('I add a stage that returns {string} with value {string}') do |key, value|
  stage = RailsAiFront::Stages::BaseStage.new("stage_#{key}")
  
  # Make the stage return specific key-value pair
  allow(stage).to receive(:perform_work).and_return(
    Dry::Monads::Success(key.to_sym => value)
  )
  
  @task.add_stage(stage)
end

When('I run the task') do
  @result = @task.run
end

Then('the task should complete successfully') do
  expect(@result).to be_success
end

Then('the task should fail') do
  expect(@result).to be_failure
end

Then('all stages should be executed') do
  expect(@task.stages.all?(&:performed?)).to be true
end

Then('stage {string} should be executed') do |stage_name|
  stage = @task.stages.find { |s| s.name == stage_name }
  expect(stage).not_to be_nil
  expect(stage.performed?).to be true
end

Then('stage {string} should not be executed') do |stage_name|
  stage = @task.stages.find { |s| s.name == stage_name }
  expect(stage).not_to be_nil
  expect(stage.performed?).to be false
end

Then('the task status should be {string}') do |status|
  expect(@task.status.to_s).to eq(status)
end

Then('the task context should include {string} with value {string}') do |key, value|
  expect(@task.context[key.to_sym]).to eq(value)
end
