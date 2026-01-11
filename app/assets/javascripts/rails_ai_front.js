/**
 * RailsAiFront - Browser-based LLM for Rails applications
 * 
 * This library provides browser-based Large Language Model capabilities
 * using WebGPU and WebAssembly through transformers.js
 */

import { ModelLoader } from './rails_ai_front/model_loader.js';
import { ChannelClient } from './rails_ai_front/channel_client.js';
import { TaskExecutor } from './rails_ai_front/task_executor.js';

class RailsAiFront {
  constructor() {
    this.modelLoader = new ModelLoader();
    this.channelClient = null;
    this.taskExecutor = null;
    this.initialized = false;
    this.config = {
      webgpuEnabled: true,
      wasmFallbackEnabled: true,
      modelCacheEnabled: true,
      maxConcurrentTasks: 5
    };
  }

  /**
   * Initialize the RailsAiFront client
   * @param {Object} options - Configuration options
   * @returns {Promise<void>}
   */
  async initialize(options = {}) {
    if (this.initialized) {
      console.warn('RailsAiFront already initialized');
      return;
    }

    console.log('Initializing RailsAiFront...');

    // Merge configuration
    this.config = { ...this.config, ...options };

    // Check browser capabilities
    const capabilities = await this.checkCapabilities();
    console.log('Browser capabilities:', capabilities);

    // Initialize model loader
    await this.modelLoader.initialize(this.config);

    // Initialize channel client
    this.channelClient = new ChannelClient(this.config);
    await this.channelClient.connect();

    // Initialize task executor
    this.taskExecutor = new TaskExecutor(
      this.modelLoader,
      this.channelClient,
      this.config
    );

    // Set up channel listeners
    this.setupChannelListeners();

    this.initialized = true;
    console.log('RailsAiFront initialized successfully');
  }

  /**
   * Check browser capabilities for WebGPU and WASM
   * @returns {Promise<Object>}
   */
  async checkCapabilities() {
    const capabilities = {
      webgpu: false,
      wasm: false,
      webgl: false
    };

    // Check WebGPU
    if ('gpu' in navigator) {
      try {
        const adapter = await navigator.gpu.requestAdapter();
        capabilities.webgpu = !!adapter;
      } catch (e) {
        console.warn('WebGPU not available:', e.message);
      }
    }

    // Check WebAssembly
    capabilities.wasm = typeof WebAssembly !== 'undefined';

    // Check WebGL (fallback)
    const canvas = document.createElement('canvas');
    capabilities.webgl = !!(
      canvas.getContext('webgl') || 
      canvas.getContext('experimental-webgl')
    );

    return capabilities;
  }

  /**
   * Set up listeners for channel messages
   */
  setupChannelListeners() {
    // Server-to-Client: Task dispatch
    this.channelClient.on('task_dispatch', async (data) => {
      console.log('Received task dispatch:', data.task_id);
      await this.taskExecutor.executeTask(data);
    });

    // Client-to-Server: Task created
    this.channelClient.on('task_created', (data) => {
      console.log('Task created:', data.task_id);
    });

    // Status updates
    this.channelClient.on('status', (data) => {
      console.log('Status update:', data);
    });

    // Errors
    this.channelClient.on('error', (data) => {
      console.error('Channel error:', data);
    });
  }

  /**
   * Request a task from the server (Client-to-Server)
   * @param {string} taskType - Type of task (inference, analysis)
   * @param {Object} params - Task parameters
   * @returns {Promise<Object>}
   */
  async requestTask(taskType, params) {
    if (!this.initialized) {
      throw new Error('RailsAiFront not initialized. Call initialize() first.');
    }

    return this.channelClient.requestTask(taskType, params);
  }

  /**
   * Run inference locally
   * @param {string} prompt - Input prompt
   * @param {Object} options - Inference options
   * @returns {Promise<Object>}
   */
  async runInference(prompt, options = {}) {
    if (!this.initialized) {
      throw new Error('RailsAiFront not initialized. Call initialize() first.');
    }

    const modelName = options.model || 'small';
    const model = await this.modelLoader.loadModel(modelName);

    return this.taskExecutor.runInferenceLocal(model, prompt, options);
  }

  /**
   * Get list of available models
   * @returns {Array<Object>}
   */
  getAvailableModels() {
    return this.modelLoader.getAvailableModels();
  }

  /**
   * Preload a model
   * @param {string} modelName - Name of model to preload
   * @returns {Promise<void>}
   */
  async preloadModel(modelName) {
    if (!this.initialized) {
      throw new Error('RailsAiFront not initialized. Call initialize() first.');
    }

    await this.modelLoader.loadModel(modelName);
  }

  /**
   * Unload a model to free memory
   * @param {string} modelName - Name of model to unload
   */
  unloadModel(modelName) {
    this.modelLoader.unloadModel(modelName);
  }

  /**
   * Get current status
   * @returns {Object}
   */
  getStatus() {
    return {
      initialized: this.initialized,
      loadedModels: this.modelLoader.getLoadedModels(),
      activeTasks: this.taskExecutor?.getActiveTasks() || [],
      channelConnected: this.channelClient?.isConnected() || false
    };
  }
}

// Create global instance
window.RailsAiFront = new RailsAiFront();

// Auto-initialize if data attribute is present
document.addEventListener('DOMContentLoaded', () => {
  const autoInit = document.querySelector('[data-rails-ai-front-auto-init]');
  if (autoInit) {
    const config = JSON.parse(autoInit.dataset.railsAiFrontConfig || '{}');
    window.RailsAiFront.initialize(config).catch(console.error);
  }
});

export default RailsAiFront;
