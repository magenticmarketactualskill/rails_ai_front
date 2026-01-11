# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-01-10

### Added
- Initial release of RailsAiFront gem
- Browser-based LLM inference using WebGPU and WebAssembly
- Bidirectional WebSocket channels (Server-to-Client and Client-to-Server)
- Functional task orchestration with dry-monads and dry-effects
- Multi-stage pipeline architecture (ModelLoading, Preprocessing, Inference, Postprocessing)
- Support for small and large models with automatic quantization
- InferenceTask for text generation
- AnalysisTask for text analysis (summarization, sentiment, classification, keyword extraction)
- Model registry with pre-configured models (Phi-3, Llama 3.2, GPT-2)
- JavaScript client with ModelLoader, ChannelClient, and TaskExecutor
- Graceful fallback from WebGPU to WASM
- Comprehensive RSpec unit tests
- Cucumber integration tests
- CLI with status, models, and validate commands
- Complete documentation and examples

### Features
- Zero server costs for AI inference
- Complete data privacy (inference happens in browser)
- Zero latency (no network round-trips)
- Rails Action Cable integration
- Configurable model selection
- Progress tracking and error handling
- Task timeout and concurrency limits

[0.1.0]: https://github.com/activedataflow/rails_ai_front/releases/tag/v0.1.0
