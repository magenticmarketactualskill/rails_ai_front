module RailsAiFront
  module Result
    include Dry::Monads[:result]
    include Dry::Monads[:do]

    # Helper method to wrap exceptions in Failure
    def safe_call
      Success(yield)
    rescue StandardError => e
      Failure(
        error: e.message,
        exception_class: e.class.name,
        backtrace: e.backtrace.first(10)
      )
    end

    # Helper to extract value or raise
    def unwrap!(result)
      case result
      when Dry::Monads::Success
        result.value!
      when Dry::Monads::Failure
        raise TaskError, "Task failed: #{result.failure}"
      else
        raise TaskError, "Invalid result type: #{result.class}"
      end
    end
  end
end
