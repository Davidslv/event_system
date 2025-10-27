# frozen_string_literal: true

require_relative 'base'

module EventSystem
  module Storage
    # In-memory event storage implementation
    # Perfect for testing, development, or short-lived applications
    class MemoryStore < Base
      attr_reader :current_session

      # Initialize a new memory-based event store
      # @param session_id [String, nil] Optional session ID, defaults to timestamp
      def initialize(session_id = nil)
        @events = []
        @current_session = session_id || Time.now.strftime("%Y%m%d_%H%M%S")
        @sessions = { @current_session => [] }
      end

      # Store an event in memory
      # @param event [EventSystem::Event] The event to store
      # @return [void]
      def store(event)
        @events << event
        @sessions[@current_session] << event
      end

      # Query for events based on options
      # @param options [Hash] Query options
      #   - type: [String] Filter by event type
      #   - start_time: [Time] Filter events after this time
      #   - end_time: [Time] Filter events before this time
      #   - session_id: [String] Filter by session ID
      #   - limit: [Integer] Limit number of results
      # @return [Array<EventSystem::Event>] Matching events
      def query(options = {})
        # Use session-specific events by default, or global events if no session specified
        if options[:session_id]
          events = @sessions[options[:session_id]] || []
        else
          # For backward compatibility, use global events when no session specified
          events = @events.dup
        end

        # Filter by type
        if options[:type]
          events = events.select { |e| e.type == options[:type] }
        end

        # Filter by time range
        if options[:start_time]
          events = events.select { |e| e.timestamp >= options[:start_time] }
        end

        if options[:end_time]
          events = events.select { |e| e.timestamp <= options[:end_time] }
        end

        # Sort by timestamp (oldest first)
        events = events.sort_by(&:timestamp)

        # Limit results
        if options[:limit]
          events = events.last(options[:limit])
        end

        events
      end

      # Load all events from a session
      # @param session_id [String, nil] Session ID to load, or current session if nil
      # @return [Array<EventSystem::Event>] Events from the session
      def load_session(session_id = nil)
        session_id ||= @current_session
        @sessions[session_id] || []
      end

      # List available sessions
      # @return [Array<String>] List of session IDs
      def list_sessions
        @sessions.keys.sort
      end

      # Get the current session ID
      # @return [String] Current session ID
      def current_session
        @current_session
      end

      # Switch to a different session
      # @param session_id [String] The session ID to switch to
      # @return [void]
      def switch_session(session_id)
        @current_session = session_id
        @sessions[session_id] ||= []
      end

      # Create a new session
      # @param session_id [String, nil] Optional session ID, defaults to timestamp
      # @return [String] The new session ID
      def create_session(session_id = nil)
        session_id ||= Time.now.strftime("%Y%m%d_%H%M%S")
        @sessions[session_id] = []
        @current_session = session_id
        session_id
      end

      # Clear all events from memory
      # @return [void]
      def clear!
        @events.clear
        @sessions.clear
        @current_session = Time.now.strftime("%Y%m%d_%H%M%S")
        @sessions[@current_session] = []
      end

      # Get total number of events stored
      # @return [Integer] Total event count
      def size
        @events.length
      end

      # Get storage statistics
      # @return [Hash] Storage statistics
      def stats
        super.merge(
          total_events: @events.length,
          sessions: @sessions.keys.length,
          current_session_events: @sessions[@current_session]&.length || 0
        )
      end
    end
  end
end
