module RailsAiFront
  module Channels
    class ClientToServerChannel < BaseChannel
      @@active_tasks = {}

      class << self
        def active_tasks
          @@active_tasks
        end

        def clear_task(task_id)
          @@active_tasks.delete(task_id)
        end
      end

      # Client initiates a task request
      def request_task(data)
        unless RailsAiFront.configuration.enable_client_to_server
          broadcast_error(
            task_id: nil,
            error: "Client-to-server channel is disabled"
          )
          return
        end

        task_type = data["task_type"]
        task_params = data["params"] || {}

        log("Received task request: #{task_type}")

        begin
          # Create task based on type
          task = create_task(task_type, task_params)
          
          # Store task
          @@active_tasks[task.id] = {
            task: task,
            user: current_user,
            requested_at: Time.current,
            status: :pending
          }

          # Send task configuration back to client
          broadcast_to_user(
            type: "task_created",
            task_id: task.id,
            task_data: task.to_h,
            timestamp: Time.current.iso8601
          )

        rescue StandardError => e
          log("Error creating task: #{e.message}", level: :error)
          broadcast_error(
            task_id: nil,
            error: "Failed to create task: #{e.message}",
            details: { task_type: task_type, exception: e.class.name }
          )
        end
      end

      # Client sends intermediate results during execution
      def send_intermediate_result(data)
        task_id = data["task_id"]
        stage = data["stage"]
        result = data["result"]

        log("Received intermediate result for task #{task_id}, stage: #{stage}")

        task_info = @@active_tasks[task_id]
        unless task_info
          log("Received intermediate result for unknown task: #{task_id}", level: :warn)
          return
        end

        # Store intermediate result
        task_info[:intermediate_results] ||= []
        task_info[:intermediate_results] << {
          stage: stage,
          result: result,
          timestamp: Time.current
        }

        # Process intermediate result if needed
        process_intermediate_result(task_info[:task], stage, result)
      end

      # Client sends final result
      def send_final_result(data)
        task_id = data["task_id"]
        success = data["success"]
        result = data["result"]
        error = data["error"]

        log("Received final result for task #{task_id}")

        task_info = @@active_tasks[task_id]
        unless task_info
          log("Received final result for unknown task: #{task_id}", level: :warn)
          return
        end

        # Update task status
        task_info[:status] = success ? :completed : :failed
        task_info[:completed_at] = Time.current
        task_info[:final_result] = result
        task_info[:error] = error

        # Process final result
        process_final_result(task_info[:task], success, result, error)

        # Clean up
        self.class.clear_task(task_id)
      end

      # Client sends progress updates
      def send_progress(data)
        task_id = data["task_id"]
        progress = data["progress"]
        stage = data["stage"]
        message = data["message"]

        task_info = @@active_tasks[task_id]
        return unless task_info

        task_info[:last_progress] = progress
        task_info[:current_stage] = stage

        log("Task #{task_id} progress: #{progress}% (stage: #{stage})")
      end

      protected

      def authorized?
        return false unless super
        RailsAiFront.configuration.enable_client_to_server
      end

      private

      def create_task(task_type, params)
        case task_type
        when "inference"
          Tasks::InferenceTask.new(
            prompt: params["prompt"],
            model: params["model"]&.to_sym || :small,
            **symbolize_options(params["options"] || {})
          )
        when "analysis"
          Tasks::AnalysisTask.new(
            text: params["text"],
            analysis_type: params["analysis_type"]&.to_sym || :summarize,
            model: params["model"]&.to_sym || :small,
            **symbolize_options(params["options"] || {})
          )
        else
          raise ArgumentError, "Unknown task type: #{task_type}"
        end
      end

      def process_intermediate_result(task, stage, result)
        # Override in your application to handle intermediate results
        # For example: save to database, trigger webhooks, etc.
        log("Processing intermediate result for stage: #{stage}")
      end

      def process_final_result(task, success, result, error)
        # Override in your application to handle final results
        # For example: save to database, trigger callbacks, etc.
        log("Processing final result: success=#{success}")
      end

      def symbolize_options(options)
        options.transform_keys(&:to_sym)
      end
    end
  end
end
