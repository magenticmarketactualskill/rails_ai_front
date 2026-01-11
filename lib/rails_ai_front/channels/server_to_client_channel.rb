module RailsAiFront
  module Channels
    class ServerToClientChannel < BaseChannel
      @@active_tasks = {}
      @@task_callbacks = {}

      class << self
        # Dispatch a task from server to client for execution
        def dispatch(task:, user:, callback: nil)
          unless RailsAiFront.configuration.enable_server_to_client
            raise ChannelError, "Server-to-client channel is disabled"
          end

          task_id = task.id

          # Store callback for when result is received
          @@task_callbacks[task_id] = callback if callback

          # Store task metadata
          @@active_tasks[task_id] = {
            task: task,
            user: user,
            dispatched_at: Time.current,
            status: :dispatched
          }

          # Broadcast task to user's browser
          broadcast_to(user, {
            type: "task_dispatch",
            task_id: task_id,
            task_data: task.to_h,
            timestamp: Time.current.iso8601
          })

          task_id
        end

        def active_tasks
          @@active_tasks
        end

        def task_callbacks
          @@task_callbacks
        end

        def clear_task(task_id)
          @@active_tasks.delete(task_id)
          @@task_callbacks.delete(task_id)
        end
      end

      # Client sends back the task result
      def receive_result(data)
        task_id = data["task_id"]
        
        unless task_id
          log("Received result without task_id", level: :error)
          return
        end

        task_info = @@active_tasks[task_id]
        
        unless task_info
          log("Received result for unknown task: #{task_id}", level: :warn)
          return
        end

        log("Received result for task #{task_id}")

        # Update task status
        task_info[:status] = data["success"] ? :completed : :failed
        task_info[:completed_at] = Time.current
        task_info[:result] = data["result"]
        task_info[:error] = data["error"]

        # Execute callback if provided
        callback = @@task_callbacks[task_id]
        if callback
          begin
            if data["success"]
              result = Success(data["result"])
            else
              result = Failure(data["error"])
            end
            
            callback.call(result)
          rescue StandardError => e
            log("Error executing callback for task #{task_id}: #{e.message}", level: :error)
          end
        end

        # Clean up
        self.class.clear_task(task_id)
      end

      # Client sends progress updates
      def receive_progress(data)
        task_id = data["task_id"]
        progress = data["progress"]
        stage = data["stage"]
        
        log("Task #{task_id} progress: #{progress}% (stage: #{stage})")

        task_info = @@active_tasks[task_id]
        return unless task_info

        task_info[:last_progress] = progress
        task_info[:current_stage] = stage
      end

      # Client reports an error
      def receive_error(data)
        task_id = data["task_id"]
        error = data["error"]
        
        log("Task #{task_id} error: #{error}", level: :error)

        task_info = @@active_tasks[task_id]
        return unless task_id

        task_info[:status] = :failed
        task_info[:error] = error
        task_info[:completed_at] = Time.current

        # Execute callback with failure
        callback = @@task_callbacks[task_id]
        if callback
          begin
            callback.call(Failure(error))
          rescue StandardError => e
            log("Error executing error callback for task #{task_id}: #{e.message}", level: :error)
          end
        end

        # Clean up
        self.class.clear_task(task_id)
      end

      protected

      def authorized?
        return false unless super
        RailsAiFront.configuration.enable_server_to_client
      end
    end
  end
end
