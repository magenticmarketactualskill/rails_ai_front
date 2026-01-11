/**
 * ModelLoader - Handles loading and managing LLM models in the browser
 * Uses transformers.js for WebGPU/WASM-based inference
 */

export class ModelLoader {
  constructor() {
    this.models = new Map();
    this.loadingPromises = new Map();
    this.config = null;
    this.transformers = null;
  }

  /**
   * Initialize the model loader
   * @param {Object} config - Configuration options
   */
  async initialize(config) {
    this.config = config;

    // Dynamically import transformers.js
    try {
      this.transformers = await import('https://cdn.jsdelivr.net/npm/@xenova/transformers@2/dist/transformers.min.js');
      
      // Configure transformers.js
      this.transformers.env.allowRemoteModels = true;
      this.transformers.env.useBrowserCache = config.modelCacheEnabled !== false;
      
      // Set backend preferences
      if (config.webgpuEnabled) {
        this.transformers.env.backends.onnx.wasm.numThreads = 1;
      }

      console.log('Transformers.js loaded successfully');
    } catch (error) {
      console.error('Failed to load transformers.js:', error);
      throw new Error('Failed to initialize model loader');
    }
  }

  /**
   * Load a model
   * @param {string} modelName - Name or identifier of the model
   * @returns {Promise<Object>} - Loaded model
   */
  async loadModel(modelName) {
    // Check if already loaded
    if (this.models.has(modelName)) {
      console.log(`Model ${modelName} already loaded`);
      return this.models.get(modelName);
    }

    // Check if currently loading
    if (this.loadingPromises.has(modelName)) {
      console.log(`Model ${modelName} is currently loading, waiting...`);
      return this.loadingPromises.get(modelName);
    }

    // Start loading
    console.log(`Loading model: ${modelName}`);
    
    const loadPromise = this._loadModelInternal(modelName);
    this.loadingPromises.set(modelName, loadPromise);

    try {
      const model = await loadPromise;
      this.models.set(modelName, model);
      this.loadingPromises.delete(modelName);
      console.log(`Model ${modelName} loaded successfully`);
      return model;
    } catch (error) {
      this.loadingPromises.delete(modelName);
      console.error(`Failed to load model ${modelName}:`, error);
      throw error;
    }
  }

  /**
   * Internal method to load a model
   * @private
   */
  async _loadModelInternal(modelName) {
    const modelId = this._resolveModelId(modelName);

    try {
      // Create pipeline for text generation
      const pipeline = await this.transformers.pipeline(
        'text-generation',
        modelId,
        {
          device: this.config.webgpuEnabled ? 'webgpu' : 'wasm',
          dtype: 'q4', // Use 4-bit quantization
        }
      );

      return {
        name: modelName,
        modelId: modelId,
        pipeline: pipeline,
        loadedAt: new Date()
      };
    } catch (error) {
      // Try fallback to WASM if WebGPU fails
      if (this.config.webgpuEnabled && this.config.wasmFallbackEnabled) {
        console.warn(`WebGPU failed for ${modelName}, falling back to WASM`);
        
        const pipeline = await this.transformers.pipeline(
          'text-generation',
          modelId,
          {
            device: 'wasm',
            dtype: 'q4',
          }
        );

        return {
          name: modelName,
          modelId: modelId,
          pipeline: pipeline,
          loadedAt: new Date(),
          backend: 'wasm'
        };
      }

      throw error;
    }
  }

  /**
   * Resolve model name to model ID
   * @private
   */
  _resolveModelId(modelName) {
    const modelMap = {
      'small': 'Xenova/Phi-3-mini-4k-instruct-q4',
      'large': 'Xenova/Llama-3.2-1B-Instruct-q4f16',
      'gpt2': 'Xenova/gpt2'
    };

    return modelMap[modelName] || modelName;
  }

  /**
   * Unload a model to free memory
   * @param {string} modelName - Name of model to unload
   */
  unloadModel(modelName) {
    if (this.models.has(modelName)) {
      const model = this.models.get(modelName);
      
      // Dispose of the pipeline if possible
      if (model.pipeline && typeof model.pipeline.dispose === 'function') {
        model.pipeline.dispose();
      }

      this.models.delete(modelName);
      console.log(`Model ${modelName} unloaded`);
    }
  }

  /**
   * Get list of loaded models
   * @returns {Array<string>}
   */
  getLoadedModels() {
    return Array.from(this.models.keys());
  }

  /**
   * Get list of available models
   * @returns {Array<Object>}
   */
  getAvailableModels() {
    return [
      {
        name: 'small',
        modelId: 'Xenova/Phi-3-mini-4k-instruct-q4',
        description: 'Phi-3 Mini - Fast, efficient model for general tasks',
        size: '~1.9GB',
        capabilities: ['text-generation', 'chat', 'code']
      },
      {
        name: 'large',
        modelId: 'Xenova/Llama-3.2-1B-Instruct-q4f16',
        description: 'Llama 3.2 - More capable model for complex reasoning',
        size: '~2.5GB',
        capabilities: ['text-generation', 'chat', 'reasoning']
      },
      {
        name: 'gpt2',
        modelId: 'Xenova/gpt2',
        description: 'GPT-2 - Lightweight model for testing',
        size: '~500MB',
        capabilities: ['text-generation']
      }
    ];
  }

  /**
   * Check if a model is loaded
   * @param {string} modelName - Name of model
   * @returns {boolean}
   */
  isModelLoaded(modelName) {
    return this.models.has(modelName);
  }

  /**
   * Get model info
   * @param {string} modelName - Name of model
   * @returns {Object|null}
   */
  getModelInfo(modelName) {
    return this.models.get(modelName) || null;
  }
}
