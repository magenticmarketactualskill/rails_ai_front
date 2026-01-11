/**
 * ChannelClient - Manages WebSocket connections to Rails Action Cable
 */

export class ChannelClient {
  constructor(config) {
    this.config = config;
    this.serverToClientChannel = null;
    this.clientToServerChannel = null;
    this.eventListeners = new Map();
    this.connected = false;
  }

  /**
   * Connect to Action Cable channels
   * @returns {Promise<void>}
   */
  async connect() {
    if (this.connected) {
      console.warn('Already connected to channels');
      return;
    }

    console.log('Connecting to Action Cable channels...');

    // Get cable instance (assumes ActionCable is available globally)
    if (typeof ActionCable === 'undefined') {
      throw new Error('ActionCable is not available. Make sure it is loaded.');
    }

    const cable = ActionCable.createConsumer();

    // Subscribe to ServerToClientChannel
    this.serverToClientChannel = cable.subscriptions.create(
      { channel: 'RailsAiFront::Channels::ServerToClientChannel' },
      {
        connected: () => {
          console.log('Connected to ServerToClientChannel');
          this.connected = true;
        },
        disconnected: () => {
          console.log('Disconnected from ServerToClientChannel');
          this.connected = false;
        },
        received: (data) => {
          this.handleMessage(data);
        }
      }
    );

    // Subscribe to ClientToServerChannel
    this.clientToServerChannel = cable.subscriptions.create(
      { channel: 'RailsAiFront::Channels::ClientToServerChannel' },
      {
        connected: () => {
          console.log('Connected to ClientToServerChannel');
        },
        disconnected: () => {
          console.log('Disconnected from ClientToServerChannel');
        },
        received: (data) => {
          this.handleMessage(data);
        }
      }
    );

    // Wait a bit for connection to establish
    await new Promise(resolve => setTimeout(resolve, 500));
  }

  /**
   * Handle incoming messages
   * @param {Object} data - Message data
   */
  handleMessage(data) {
    const messageType = data.type;
    
    console.log('Received message:', messageType, data);

    // Emit event to listeners
    this.emit(messageType, data);
  }

  /**
   * Register event listener
   * @param {string} event - Event name
   * @param {Function} callback - Callback function
   */
  on(event, callback) {
    if (!this.eventListeners.has(event)) {
      this.eventListeners.set(event, []);
    }
    this.eventListeners.get(event).push(callback);
  }

  /**
   * Remove event listener
   * @param {string} event - Event name
   * @param {Function} callback - Callback function
   */
  off(event, callback) {
    if (!this.eventListeners.has(event)) return;

    const listeners = this.eventListeners.get(event);
    const index = listeners.indexOf(callback);
    if (index > -1) {
      listeners.splice(index, 1);
    }
  }

  /**
   * Emit event to listeners
   * @param {string} event - Event name
   * @param {Object} data - Event data
   */
  emit(event, data) {
    if (!this.eventListeners.has(event)) return;

    const listeners = this.eventListeners.get(event);
    listeners.forEach(callback => {
      try {
        callback(data);
      } catch (error) {
        console.error(`Error in event listener for ${event}:`, error);
      }
    });
  }

  /**
   * Send result back to server (Server-to-Client flow)
   * @param {string} taskId - Task ID
   * @param {boolean} success - Whether task succeeded
   * @param {Object} result - Task result
   * @param {Object} error - Error information if failed
   */
  sendResult(taskId, success, result, error = null) {
    if (!this.serverToClientChannel) {
      throw new Error('ServerToClientChannel not connected');
    }

    this.serverToClientChannel.perform('receive_result', {
      task_id: taskId,
      success: success,
      result: result,
      error: error
    });
  }

  /**
   * Send progress update (Server-to-Client flow)
   * @param {string} taskId - Task ID
   * @param {number} progress - Progress percentage (0-100)
   * @param {string} stage - Current stage name
   */
  sendProgress(taskId, progress, stage) {
    if (!this.serverToClientChannel) return;

    this.serverToClientChannel.perform('receive_progress', {
      task_id: taskId,
      progress: progress,
      stage: stage
    });
  }

  /**
   * Send error (Server-to-Client flow)
   * @param {string} taskId - Task ID
   * @param {Object} error - Error information
   */
  sendError(taskId, error) {
    if (!this.serverToClientChannel) return;

    this.serverToClientChannel.perform('receive_error', {
      task_id: taskId,
      error: error
    });
  }

  /**
   * Request a task from server (Client-to-Server flow)
   * @param {string} taskType - Type of task
   * @param {Object} params - Task parameters
   * @returns {Promise<Object>}
   */
  async requestTask(taskType, params) {
    if (!this.clientToServerChannel) {
      throw new Error('ClientToServerChannel not connected');
    }

    return new Promise((resolve, reject) => {
      // Set up one-time listener for task_created event
      const handleTaskCreated = (data) => {
        this.off('task_created', handleTaskCreated);
        this.off('error', handleError);
        resolve(data);
      };

      const handleError = (data) => {
        this.off('task_created', handleTaskCreated);
        this.off('error', handleError);
        reject(new Error(data.error));
      };

      this.on('task_created', handleTaskCreated);
      this.on('error', handleError);

      // Send request
      this.clientToServerChannel.perform('request_task', {
        task_type: taskType,
        params: params
      });

      // Timeout after 10 seconds
      setTimeout(() => {
        this.off('task_created', handleTaskCreated);
        this.off('error', handleError);
        reject(new Error('Task request timeout'));
      }, 10000);
    });
  }

  /**
   * Send intermediate result (Client-to-Server flow)
   * @param {string} taskId - Task ID
   * @param {string} stage - Stage name
   * @param {Object} result - Intermediate result
   */
  sendIntermediateResult(taskId, stage, result) {
    if (!this.clientToServerChannel) return;

    this.clientToServerChannel.perform('send_intermediate_result', {
      task_id: taskId,
      stage: stage,
      result: result
    });
  }

  /**
   * Send final result (Client-to-Server flow)
   * @param {string} taskId - Task ID
   * @param {boolean} success - Whether task succeeded
   * @param {Object} result - Final result
   * @param {Object} error - Error information if failed
   */
  sendFinalResult(taskId, success, result, error = null) {
    if (!this.clientToServerChannel) return;

    this.clientToServerChannel.perform('send_final_result', {
      task_id: taskId,
      success: success,
      result: result,
      error: error
    });
  }

  /**
   * Send progress (Client-to-Server flow)
   * @param {string} taskId - Task ID
   * @param {number} progress - Progress percentage
   * @param {string} stage - Current stage
   * @param {string} message - Progress message
   */
  sendProgressToServer(taskId, progress, stage, message) {
    if (!this.clientToServerChannel) return;

    this.clientToServerChannel.perform('send_progress', {
      task_id: taskId,
      progress: progress,
      stage: stage,
      message: message
    });
  }

  /**
   * Check if connected
   * @returns {boolean}
   */
  isConnected() {
    return this.connected;
  }
}
