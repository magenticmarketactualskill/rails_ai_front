# RailsAiFront Implementation Guide

## Overview

RailsAiFront is a Ruby gem that enables Rails applications to run Large Language Models directly in users' browsers using WebGPU and WebAssembly. This guide provides comprehensive information about the gem's architecture, implementation, and usage patterns.

## Architecture

### Core Components

The gem is built around four main architectural layers that work together to provide browser-based AI capabilities while maintaining clean separation of concerns and functional programming principles.

#### 1. Task Orchestration Layer

The task orchestration layer manages the execution of multi-stage AI workflows using functional programming patterns. Tasks represent complete operations (like text generation or analysis) while stages represent individual steps within those operations.

**BaseTask** serves as the foundation for all task types. It manages a collection of stages, executes them sequentially, handles errors gracefully, and maintains execution context throughout the pipeline. Tasks use the Result monad pattern from dry-monads to represent success or failure states explicitly, making error handling predictable and composable.

**BaseStage** provides the building blocks for task execution. Each stage has three possible states: not executed, successfully executed with data, or failed with error information. Stages check preconditions before execution, perform their specific work, and return explicit success or failure results. The stage lifecycle includes initialization, precondition checking, work execution, and result capture.

#### 2. Communication Layer

The communication layer handles bidirectional data flow between Rails servers and browser clients using Action Cable WebSocket channels.

**ServerToClientChannel** enables the server to dispatch tasks to browsers for execution. The server creates a task, dispatches it to a specific user's browser, and provides a callback for handling results. The browser executes the task using its local GPU, sends progress updates during execution, and returns the final result to the server. This pattern is ideal for background processing, batch operations, and server-initiated AI workflows.

**ClientToServerChannel** allows browsers to request task execution from the server. The browser requests a task by type and parameters, the server creates and configures the task, the browser executes it locally, and results are sent back for server-side processing. This pattern works well for user-initiated operations, interactive features, and client-driven workflows.

#### 3. Model Management Layer

The model management layer handles LLM model configuration, registration, and metadata.

**ModelRegistry** maintains a catalog of available models with their configurations. It provides methods to register new models, find models by name, filter by size (small or large), and retrieve all available models. The registry comes pre-configured with several models including Phi-3-mini for fast inference, Llama 3.2 for complex reasoning, and GPT-2 for testing.

**ModelConfig** encapsulates model metadata including model ID, size category, parameter count, quantization level, context window length, capabilities, estimated download size, and description. This configuration helps clients make informed decisions about which model to load based on their requirements.

#### 4. JavaScript Client Layer

The JavaScript client layer runs in the browser and handles model loading, task execution, and server communication.

**ModelLoader** manages the loading and caching of LLM models in the browser. It dynamically imports transformers.js, configures WebGPU or WASM backends, loads models on demand with progress tracking, caches models in browser storage, and gracefully falls back from WebGPU to WASM when needed.

**ChannelClient** manages WebSocket connections to Rails Action Cable. It establishes connections to both server-to-client and client-to-server channels, handles incoming messages and events, sends results and progress updates, and provides an event-based API for communication.

**TaskExecutor** executes AI tasks in the browser. It receives task definitions from the server, executes stages sequentially, runs inference using loaded models, sends progress updates, handles errors gracefully, and returns results to the server.

## Task Pipeline

### Standard Inference Pipeline

A typical inference task flows through four stages, each building on the results of the previous stage.

**Model Loading Stage** loads the specified LLM model into browser memory. It checks if the model is already loaded, downloads and initializes the model if needed, configures the inference backend (WebGPU or WASM), and returns the loaded model in the context.

**Preprocessing Stage** prepares the input text for inference. It sanitizes and validates input, applies any text transformations, truncates to maximum length if needed, and applies prompt templates if configured.

**Inference Stage** runs the actual LLM inference. It prepares inference parameters (temperature, top_p, max_tokens), executes the model pipeline, monitors progress, and returns the raw model output.

**Postprocessing Stage** cleans and formats the model output. It extracts text from the model result, removes the original prompt if included, applies length limits, formats as JSON if requested, and calculates metadata about the output.

### Custom Pipelines

You can create custom task types with specialized stages by subclassing BaseTask and BaseStage, adding domain-specific stages, implementing custom preconditions, and handling specialized data formats.

## Configuration

### Server Configuration

Configure RailsAiFront in a Rails initializer to set default models, enable or disable channels, configure performance limits, and set browser capabilities.

### Client Configuration

Configure the JavaScript client to enable or disable WebGPU, configure WASM fallback, set model caching preferences, and limit concurrent tasks.

## Usage Patterns

### Pattern 1: Server-Initiated Processing

The server dispatches a task to the browser for execution. This pattern is useful for background processing, batch operations, and server-initiated workflows. The server creates the task, dispatches it with a callback, and the callback handles the result when execution completes.

### Pattern 2: Client-Initiated Processing

The browser requests a task from the server. This pattern works well for user interactions, real-time features, and client-driven workflows. The browser requests the task, the server creates and configures it, and the browser executes and returns results.

### Pattern 3: Standalone Browser Inference

The browser runs inference without server coordination. This pattern is ideal for offline operation, privacy-sensitive data, and low-latency requirements. The client loads the model and runs inference directly without server involvement.

## Error Handling

### Result Monad Pattern

All stages and tasks return Result monads (Success or Failure). This makes error handling explicit and composable. You can chain operations safely, handle errors at the appropriate level, and maintain type safety throughout the pipeline.

### Error Recovery

The gem provides several error recovery mechanisms including graceful degradation from WebGPU to WASM, automatic retry for transient failures, timeout handling for long-running tasks, and detailed error reporting with context.

## Performance Considerations

### Model Selection

Choose models based on your requirements. Small models (1-2GB) provide fast inference and low memory usage, suitable for frequent operations. Large models (2-3GB) offer better quality and more capabilities, suitable for complex tasks.

### Caching Strategy

Enable browser model caching to avoid re-downloading models on each page load. Models are cached in browser storage and persist across sessions. The first load downloads the model, subsequent loads use the cached version.

### Concurrency Management

Limit concurrent tasks to prevent browser resource exhaustion. Configure max_concurrent_tasks based on typical user hardware. Queue additional tasks when the limit is reached.

### Memory Management

Unload models when not needed to free browser memory. Monitor memory usage in development, and implement model lifecycle management for production use.

## Testing

### Unit Testing with RSpec

Test individual components in isolation including stages, tasks, models, and configuration. Use mocks and stubs for external dependencies.

### Integration Testing with Cucumber

Test complete workflows end-to-end including task execution, channel communication, and error handling. Use realistic scenarios that match production usage.

## Security Considerations

### Data Privacy

All inference happens in the browser, so user data never leaves the client. This provides complete privacy for sensitive data, compliance with data protection regulations, and no server-side data storage requirements.

### Model Integrity

Models are loaded from trusted sources (Hugging Face). Verify model checksums if needed, use HTTPS for all model downloads, and implement content security policies.

### Channel Authorization

Implement proper authorization in your channels to verify user identity before dispatching tasks, check permissions for sensitive operations, and rate limit to prevent abuse.

## Deployment

### Production Checklist

Before deploying to production, ensure you have configured appropriate model defaults, enabled only needed channels, set reasonable timeout and concurrency limits, implemented proper authorization, tested on target browsers, monitored memory usage, and documented usage patterns for your team.

### Browser Compatibility

The gem requires modern browsers with WebGPU support. Chrome 113+ provides full WebGPU support, Safari 18+ has WebGPU support, and Firefox latest versions work with WASM fallback. Always provide WASM fallback for broader compatibility.

## Troubleshooting

### Common Issues

**Models not loading**: Check browser console for errors, verify internet connectivity, ensure sufficient browser memory, and try WASM fallback if WebGPU fails.

**Slow inference**: Use smaller models for faster inference, enable model caching, reduce max_tokens parameter, and consider upgrading user hardware.

**Channel connection failures**: Verify Action Cable is configured, check WebSocket connectivity, ensure proper authorization, and review server logs for errors.

**Memory issues**: Unload unused models, limit concurrent tasks, use smaller models, and monitor browser memory usage.

## Advanced Topics

### Custom Stages

Create specialized stages for your domain by subclassing BaseStage, implementing perform_work method, defining preconditions, and handling domain-specific data.

### Custom Tasks

Build complex workflows by subclassing BaseTask, composing multiple stages, implementing conditional logic, and handling task-specific configuration.

### Model Registration

Add custom models to the registry by registering with ModelRegistry, providing complete configuration, testing thoroughly, and documenting capabilities.

## Contributing

Contributions are welcome! Please read the contributing guidelines, write tests for new features, follow the code style, and submit pull requests.

## Resources

- [API Documentation](https://rubydoc.info/gems/rails_ai_front)
- [GitHub Repository](https://github.com/activedataflow/rails_ai_front)
- [transformers.js Documentation](https://huggingface.co/docs/transformers.js)
- [WebGPU Specification](https://www.w3.org/TR/webgpu/)
- [dry-monads Documentation](https://dry-rb.org/gems/dry-monads/)

---

*This guide is part of the RailsAiFront gem documentation. For more information, visit the project repository.*
