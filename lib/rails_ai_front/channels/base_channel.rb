module RailsAiFront
  module Channels
    class BaseChannel < ActionCable::Channel::Base
      include RailsAiFront::Result

      def subscribed
        return reject unless authorized?

        stream_for current_user
        log("User #{current_user_id} subscribed to #{self.class.name}")
      end

      def unsubscribed
        log("User #{current_user_id} unsubscribed from #{self.class.name}")
      end

      protected

      def current_user
        # Override in your application to provide the current user
        # This is a placeholder implementation
        connection.current_user if connection.respond_to?(:current_user)
      end

      def current_user_id
        current_user&.id || "anonymous"
      end

      def authorized?
        # Override in your application to implement authorization
        # Default: allow all connections
        true
      end

      def broadcast_to_user(data)
        self.class.broadcast_to(current_user, data)
      end

      def broadcast_status(task_id:, status:, message: nil, progress: nil)
        broadcast_to_user(
          type: "status",
          task_id: task_id,
          status: status,
          message: message,
          progress: progress,
          timestamp: Time.current.iso8601
        )
      end

      def broadcast_error(task_id:, error:, details: nil)
        broadcast_to_user(
          type: "error",
          task_id: task_id,
          error: error,
          details: details,
          timestamp: Time.current.iso8601
        )
      end

      def broadcast_result(task_id:, result:, metadata: nil)
        broadcast_to_user(
          type: "result",
          task_id: task_id,
          result: result,
          metadata: metadata,
          timestamp: Time.current.iso8601
        )
      end

      def log(message, level: :info)
        logger = RailsAiFront.configuration.logger
        return unless logger

        logger.public_send(level, "[#{self.class.name}] #{message}")
      end
    end
  end
end
