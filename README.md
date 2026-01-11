# RailsAiFront

[![Gem Version](https://badge.fury.io/rb/rails_ai_front.svg)](https://badge.fury.io/rb/rails_ai_front)
[![Build Status](https://github.com/activedataflow/rails_ai_front/workflows/CI/badge.svg)](https://github.com/activedataflow/rails_ai_front/actions)

**Browser-based Large Language Model capabilities for Rails applications**

RailsAiFront is a Ruby gem that brings zero-cost AI inference to your Rails applications by running Large Language Models directly in users' browsers using WebGPU and WebAssembly. With bidirectional WebSocket channels, you can orchestrate complex AI workflows while keeping your server costs at zero and your users' data completely private.

## 🚀 Key Features

- **Zero Server Costs** - All AI inference runs on client GPUs, eliminating API costs
- **Complete Privacy** - User data never leaves the browser
- **Zero Latency** - No network round-trips for inference operations
- **Bidirectional Communication** - WebSocket channels for server→client and client→server task execution
- **Functional Task Orchestration** - Multi-stage pipelines with explicit state management using dry-monads
- **Multiple Model Sizes** - Support for both small (fast) and large (capable) models
- **WebGPU Acceleration** - Leverages modern browser GPU capabilities for fast inference
- **Graceful Fallbacks** - Automatically falls back to WASM when WebGPU is unavailable
- **Rails Integration** - Seamless integration with Action Cable and Rails conventions

## 📋 Requirements

- Ruby >= 3.3.6
- Rails >= 7.0
- Modern browser with WebGPU support (Chrome 113+, Safari 18+, Firefox latest)

## 📦 Installation

Add this line to your application's Gemfile:

```ruby
gem 'rails_ai_front'
```

And then execute:

```bash
bundle install
```

Or install it yourself as:

```bash
gem install rails_ai_front
```

## ⚙️ Configuration

Create an initializer at `config/initializers/rails_ai_front.rb`:

```ruby
RailsAiFront.configure do |config|
  # Model configuration
  config.default_small_model = "Xenova/Phi-3-mini-4k-instruct-q4"
  config.default_large_model = "Xenova/Llama-3.2-1B-Instruct-q4f16"
  
  # Channel configuration
  config.enable_server_to_client = true
  config.enable_client_to_server = true
  
  # Performance configuration
  config.max_concurrent_tasks = 5
  config.task_timeout = 300 # seconds
  
  # Browser configuration
  config.model_cache_enabled = true
  config.webgpu_enabled = true
  config.wasm_fallback_enabled = true
end
```

## 🎯 Usage

### JavaScript Client Initialization

Add to your application layout:

```html
<div data-rails-ai-front-auto-init 
     data-rails-ai-front-config='{"webgpuEnabled": true}'></div>

<script type="module">
  import RailsAiFront from 'rails_ai_front';
  
  // Auto-initialization happens via data attribute
  // Or manually initialize:
  // await RailsAiFront.initialize();
</script>
```

### Server-to-Client: Dispatch Tasks from Rails

In your Rails controller:

```ruby
class ArticlesController < ApplicationController
  def generate_summary
    task = RailsAiFront::Tasks::InferenceTask.new(
      prompt: "Summarize: #{@article.content}",
      model: :small,
      inference: { max_tokens: 200 }
    )
    
    RailsAiFront::Channels::ServerToClientChannel.dispatch(
      task: task,
      user: current_user,
      callback: method(:handle_summary_result)
    )
    
    render json: { task_id: task.id, status: 'dispatched' }
  end
  
  private
  
  def handle_summary_result(result)
    if result.success?
      @article.update(summary: result.value![:processed_output])
      ActionCable.server.broadcast("article_#{@article.id}", {
        type: 'summary_complete',
        summary: result.value![:processed_output]
      })
    else
      Rails.logger.error("Summary generation failed: #{result.failure}")
    end
  end
end
```

### Client-to-Server: Request Tasks from Browser

In your JavaScript:

```javascript
// Request an inference task
const result = await RailsAiFront.requestTask('inference', {
  prompt: 'What is the meaning of life?',
  model: 'small',
  options: {
    max_tokens: 512,
    temperature: 0.7
  }
});

console.log('Task created:', result.task_id);

// Or run inference locally without server coordination
const output = await RailsAiFront.runInference(
  'Explain quantum computing',
  { model: 'large', max_tokens: 1000 }
);

console.log('Generated text:', output);
```

### Creating Custom Tasks

```ruby
class CustomAnalysisTask < RailsAiFront::Tasks::BaseTask
  def initialize(data:, **options)
    super(options)
    
    @context = { data: data }
    
    # Add custom stages
    add_stage(CustomPreprocessingStage.new)
    add_stage(RailsAiFront::Stages::ModelLoadingStage.new('small'))
    add_stage(RailsAiFront::Stages::InferenceStage.new)
    add_stage(CustomPostprocessingStage.new)
  end
end
```

### Creating Custom Stages

```ruby
class CustomPreprocessingStage < RailsAiFront::Stages::BaseStage
  def initialize
    super('custom_preprocessing')
  end
  
  private
  
  def perform_work(context)
    data = context[:data]
    
    # Your custom preprocessing logic
    processed = data.transform_values(&:upcase)
    
    Success(
      stage: name,
      processed_data: processed,
      original_data: data
    )
  end
  
  def preconditions_met?(context)
    context[:data].present?
  end
end
```

## 🏗️ Architecture

### Task Orchestration

RailsAiFront uses a functional programming approach with explicit state management:

```ruby
task = RailsAiFront::Tasks::InferenceTask.new(prompt: "Hello, AI!")
result = task.run

case result
when Dry::Monads::Success
  puts "Success: #{result.value![:processed_output]}"
when Dry::Monads::Failure
  puts "Failed: #{result.failure[:error]}"
end
```

### Stage Lifecycle

Each stage has three possible states:
- `nil` - Not yet executed
- `Success(data)` - Executed successfully with data
- `Failure(error)` - Failed with error information

### WebSocket Channels

**ServerToClientChannel** - Server dispatches tasks to browser for execution:
1. Server creates task and dispatches to user's browser
2. Browser executes task using local LLM
3. Browser sends progress updates
4. Browser sends final result back to server
5. Server processes result via callback

**ClientToServerChannel** - Browser requests tasks from server:
1. Browser requests task creation
2. Server creates and configures task
3. Browser executes task locally
4. Browser sends intermediate and final results
5. Server processes and stores results

## 🧪 Testing

### RSpec

Run unit tests:

```bash
bundle exec rspec
```

Example test:

```ruby
RSpec.describe RailsAiFront::Tasks::InferenceTask do
  it 'creates task with prompt' do
    task = described_class.new(prompt: "Test prompt")
    expect(task.prompt).to eq("Test prompt")
    expect(task.stages.length).to eq(4)
  end
end
```

### Cucumber

Run integration tests:

```bash
bundle exec cucumber
```

Example feature:

```gherkin
Feature: Inference Task
  Scenario: Execute inference task
    Given I create an inference task with prompt "Test"
    When I run the inference task
    Then all inference stages should be executed
    And the task should complete successfully
```

## 📊 Available Models

### Small Models (Fast, ~1-2GB)
- **Phi-3-mini** - Microsoft's efficient 3.8B parameter model
- **GPT-2** - Lightweight 124M parameter model for testing

### Large Models (Capable, ~2-3GB)
- **Llama 3.2** - Meta's 1B parameter model for complex reasoning

All models use 4-bit quantization for optimal performance and size.

## 🔧 CLI

The gem includes a CLI for management tasks:

```bash
# Check gem status
rails_ai_front status

# List available models
rails_ai_front models

# Validate configuration
rails_ai_front validate
```

## 🎨 UML Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                     Rails Application                        │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌──────────────┐         ┌──────────────────────────┐      │
│  │ Controllers  │────────▶│  RailsAiFront::Tasks     │      │
│  └──────────────┘         │  - InferenceTask         │      │
│                           │  - AnalysisTask          │      │
│                           └────────┬─────────────────┘      │
│                                    │                         │
│                                    ▼                         │
│                           ┌──────────────────────────┐      │
│                           │  RailsAiFront::Stages    │      │
│                           │  - ModelLoadingStage     │      │
│                           │  - PreprocessingStage    │      │
│                           │  - InferenceStage        │      │
│                           │  - PostprocessingStage   │      │
│                           └────────┬─────────────────┘      │
│                                    │                         │
│                                    ▼                         │
│  ┌──────────────────────────────────────────────────┐      │
│  │         Action Cable Channels                     │      │
│  │  ┌────────────────────┐  ┌──────────────────┐   │      │
│  │  │ServerToClientChannel│  │ClientToServerChannel│   │      │
│  │  └────────────────────┘  └──────────────────┘   │      │
│  └──────────────┬───────────────────┬───────────────┘      │
└─────────────────┼───────────────────┼──────────────────────┘
                  │                   │
                  │   WebSocket       │
                  │                   │
┌─────────────────┼───────────────────┼──────────────────────┐
│                 ▼                   ▼                       │
│  ┌──────────────────────────────────────────────────┐      │
│  │           Browser (JavaScript)                    │      │
│  │                                                    │      │
│  │  ┌────────────────┐    ┌──────────────────┐     │      │
│  │  │  ModelLoader   │    │  TaskExecutor    │     │      │
│  │  │  - WebGPU      │───▶│  - Execute tasks │     │      │
│  │  │  - WASM        │    │  - Run stages    │     │      │
│  │  │  - transformers.js  │  - Send results  │     │      │
│  │  └────────────────┘    └──────────────────┘     │      │
│  │                                                    │      │
│  │  ┌────────────────────────────────────────┐      │      │
│  │  │         ChannelClient                   │      │      │
│  │  │  - WebSocket communication             │      │      │
│  │  │  - Event handling                      │      │      │
│  │  └────────────────────────────────────────┘      │      │
│  └──────────────────────────────────────────────────┘      │
│                     Browser Environment                      │
└─────────────────────────────────────────────────────────────┘
```

## 🤝 Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/activedataflow/rails_ai_front.

## 📄 License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## 🙏 Acknowledgments

- Built with [dry-monads](https://dry-rb.org/gems/dry-monads/) and [dry-effects](https://dry-rb.org/gems/dry-effects/)
- Powered by [transformers.js](https://huggingface.co/docs/transformers.js) from Hugging Face
- Inspired by the functional_task_supervisor pattern
- Models from [Hugging Face](https://huggingface.co/)

## 📚 Additional Resources

- [API Documentation](https://rubydoc.info/gems/rails_ai_front)
- [Examples Repository](https://github.com/activedataflow/rails_ai_front-examples)
- [WebGPU Specification](https://www.w3.org/TR/webgpu/)
- [transformers.js Documentation](https://huggingface.co/docs/transformers.js)

---

Made with ❤️ by the Rails AI Front Team
