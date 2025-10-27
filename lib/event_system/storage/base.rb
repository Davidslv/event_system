# frozen_string_literal: true

module EventSystem
  module Storage
    # Abstract base class for event storage implementations
    # All concrete event store classes should implement these methods
    class Base
      # Store an event
      # @param event [EventSystem::Event] The event to store
      # @return [void]
      def store(event)
        raise NotImplementedError, "#{self.class} must implement store(event)"
      end

      # Query for events based on options
      # @param options [Hash] Query options (type, time range, limit, etc.)
      # @return [Array<EventSystem::Event>] Matching events
      def query(options = {})
        raise NotImplementedError, "#{self.class} must implement query(options)"
      end

      # Load all events from a session
      # @param session_id [String, nil] Session ID to load, or current session if nil
      # @return [Array<EventSystem::Event>] Events from the session
      def load_session(session_id = nil)
        raise NotImplementedError, "#{self.class} must implement load_session(session_id)"
      end

      # List available sessions
      # @return [Array<String>] List of session IDs
      def list_sessions
        raise NotImplementedError, "#{self.class} must implement list_sessions"
      end

      # Get the current session ID
      # @return [String, nil] Current session ID
      def current_session
        raise NotImplementedError, "#{self.class} must implement current_session"
      end

      # Close the event store and release resources
      # @return [void]
      def close
        # Optional method, default implementation does nothing
      end

      # Check if the storage is available
      # @return [Boolean] True if storage is ready for use
      def available?
        true
      end

      # Get storage statistics
      # @return [Hash] Storage statistics
      def stats
        {
          type: self.class.name,
          available: available?,
          sessions: list_sessions.length
        }
      end
    end
  end
end
