Given('I create an inference task with prompt {string}') do |prompt|
  @inference_task = RailsAiFront::Tasks::InferenceTask.new(prompt: prompt)
end

Given('I create an inference task with prompt {string} and model {string}') do |prompt, model|
  model_param = model == 'large' ? :large : model
  @inference_task = RailsAiFront::Tasks::InferenceTask.new(
    prompt: prompt,
    model: model_param
  )
end

When('I run the inference task') do
  @result = @inference_task.run
end

Then('the task should have a prompt') do
  expect(@inference_task.prompt).not_to be_nil
  expect(@inference_task.prompt).to be_a(String)
end

Then('the task should use the small model') do
  expect(@inference_task.model_type).to eq(:small)
  expect(@inference_task.context[:model_name]).to eq(
    RailsAiFront.configuration.default_small_model
  )
end

Then('the task should use the large model') do
  expect(@inference_task.model_type).to eq(:large)
  expect(@inference_task.context[:model_name]).to eq(
    RailsAiFront.configuration.default_large_model
  )
end

Then('the task should use model {string}') do |model_name|
  expect(@inference_task.context[:model_name]).to eq(model_name)
end

Then('the task should have {int} stages') do |count|
  expect(@inference_task.stages.length).to eq(count)
end

Then('all inference stages should be executed') do
  expect(@inference_task.stages.all?(&:performed?)).to be true
end
