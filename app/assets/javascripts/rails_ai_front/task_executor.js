/**
 * TaskExecutor - Executes AI tasks in the browser
 */

export class TaskExecutor {
  constructor(modelLoader, channelClient, config) {
    this.modelLoader = modelLoader;
    this.channelClient = channelClient;
    this.config = config;
    this.activeTasks = new Map();
  }

  /**
   * Execute a task dispatched from the server
   * @param {Object} taskData - Task data from server
   * @returns {Promise<void>}
   */
  async executeTask(taskData) {
    const taskId = taskData.task_id;
    const task = taskData.task_data;

    console.log(`Executing task ${taskId}:`, task);

    this.activeTasks.set(taskId, {
      id: taskId,
      startedAt: new Date(),
      status: 'running'
    });

    try {
      // Execute stages sequentially
      const context = { ...task.context };
      const stages = task.stages || [];

      for (let i = 0; i < stages.length; i++) {
        const stage = stages[i];
        const progress = ((i + 1) / stages.length) * 100;

        // Send progress update
        this.channelClient.sendProgress(taskId, progress, stage.name);

        // Execute stage
        const stageResult = await this.executeStage(stage, context);

        // Merge result into context
        Object.assign(context, stageResult);
      }

      // Send final result
      this.channelClient.sendResult(taskId, true, context);

      // Clean up
      this.activeTasks.delete(taskId);

    } catch (error) {
      console.error(`Task ${taskId} failed:`, error);

      // Send error
      this.channelClient.sendError(taskId, {
        message: error.message,
        stack: error.stack
      });

      // Clean up
      this.activeTasks.delete(taskId);
    }
  }

  /**
   * Execute a single stage
   * @param {Object} stage - Stage definition
   * @param {Object} context - Current context
   * @returns {Promise<Object>}
   */
  async executeStage(stage, context) {
    console.log(`Executing stage: ${stage.name}`);

    switch (stage.name) {
      case 'model_loading':
        return this.executeModelLoadingStage(stage, context);
      
      case 'preprocessing':
        return this.executePreprocessingStage(stage, context);
      
      case 'inference':
        return this.executeInferenceStage(stage, context);
      
      case 'postprocessing':
        return this.executePostprocessingStage(stage, context);
      
      default:
        console.warn(`Unknown stage: ${stage.name}`);
        return {};
    }
  }

  /**
   * Execute model loading stage
   * @param {Object} stage - Stage definition
   * @param {Object} context - Current context
   * @returns {Promise<Object>}
   */
  async executeModelLoadingStage(stage, context) {
    const modelName = context.model_name || context.model_type || 'small';
    
    console.log(`Loading model: ${modelName}`);
    const model = await this.modelLoader.loadModel(modelName);

    return {
      model: model,
      model_loaded: true
    };
  }

  /**
   * Execute preprocessing stage
   * @param {Object} stage - Stage definition
   * @param {Object} context - Current context
   * @returns {Promise<Object>}
   */
  async executePreprocessingStage(stage, context) {
    const input = context.prompt || context.input || context.text;
    
    if (!input) {
      throw new Error('No input provided for preprocessing');
    }

    // Simple preprocessing: trim whitespace
    const processedInput = input.trim();

    return {
      processed_input: processedInput,
      original_input: input
    };
  }

  /**
   * Execute inference stage
   * @param {Object} stage - Stage definition
   * @param {Object} context - Current context
   * @returns {Promise<Object>}
   */
  async executeInferenceStage(stage, context) {
    const model = context.model;
    const input = context.processed_input || context.prompt || context.input;

    if (!model || !model.pipeline) {
      throw new Error('Model not loaded');
    }

    if (!input) {
      throw new Error('No input provided for inference');
    }

    console.log('Running inference...');

    // Get inference options from stage or use defaults
    const options = stage.options || {};
    const inferenceOptions = {
      max_new_tokens: options.max_tokens || 512,
      temperature: options.temperature || 0.7,
      top_p: options.top_p || 0.9,
      top_k: options.top_k || 50,
      do_sample: options.do_sample !== false,
      repetition_penalty: options.repetition_penalty || 1.1
    };

    // Run inference
    const result = await model.pipeline(input, inferenceOptions);

    console.log('Inference complete');

    return {
      inference_result: result,
      raw_output: result
    };
  }

  /**
   * Execute postprocessing stage
   * @param {Object} stage - Stage definition
   * @param {Object} context - Current context
   * @returns {Promise<Object>}
   */
  async executePostprocessingStage(stage, context) {
    const inferenceResult = context.inference_result || context.raw_output;

    if (!inferenceResult) {
      throw new Error('No inference result to postprocess');
    }

    // Extract text from result
    let outputText = '';
    if (Array.isArray(inferenceResult)) {
      outputText = inferenceResult[0]?.generated_text || '';
    } else if (typeof inferenceResult === 'object') {
      outputText = inferenceResult.generated_text || inferenceResult.text || '';
    } else {
      outputText = String(inferenceResult);
    }

    // Remove the original prompt from output if it's included
    const originalInput = context.original_input || context.prompt;
    if (originalInput && outputText.startsWith(originalInput)) {
      outputText = outputText.substring(originalInput.length).trim();
    }

    return {
      output_text: outputText,
      processed_output: outputText,
      final_result: outputText
    };
  }

  /**
   * Run inference locally without server coordination
   * @param {Object} model - Loaded model
   * @param {string} prompt - Input prompt
   * @param {Object} options - Inference options
   * @returns {Promise<string>}
   */
  async runInferenceLocal(model, prompt, options = {}) {
    if (!model || !model.pipeline) {
      throw new Error('Model not loaded');
    }

    const inferenceOptions = {
      max_new_tokens: options.max_tokens || 512,
      temperature: options.temperature || 0.7,
      top_p: options.top_p || 0.9,
      top_k: options.top_k || 50,
      do_sample: options.do_sample !== false,
      repetition_penalty: options.repetition_penalty || 1.1
    };

    const result = await model.pipeline(prompt, inferenceOptions);

    // Extract text
    let outputText = '';
    if (Array.isArray(result)) {
      outputText = result[0]?.generated_text || '';
    } else if (typeof result === 'object') {
      outputText = result.generated_text || result.text || '';
    } else {
      outputText = String(result);
    }

    // Remove prompt from output if included
    if (outputText.startsWith(prompt)) {
      outputText = outputText.substring(prompt.length).trim();
    }

    return outputText;
  }

  /**
   * Get list of active tasks
   * @returns {Array<Object>}
   */
  getActiveTasks() {
    return Array.from(this.activeTasks.values());
  }

  /**
   * Cancel a task
   * @param {string} taskId - Task ID to cancel
   */
  cancelTask(taskId) {
    if (this.activeTasks.has(taskId)) {
      this.activeTasks.delete(taskId);
      console.log(`Task ${taskId} cancelled`);
    }
  }
}
