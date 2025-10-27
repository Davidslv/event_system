# frozen_string_literal: true

require 'fileutils'
require 'json'
require_relative 'base'

module EventSystem
  module Storage
    # File-based event storage implementation
    # Events are stored in JSONL (JSON Lines) format, one event per line
    class FileStore < Base
      attr_reader :current_session, :storage_path

      # Initialize a new file-based event store
      # @param directory [String] The directory to store event files in
      # @param session_id [String, nil] Optional session ID, defaults to timestamp
      def initialize(directory = "event_logs", session_id = nil)
        @directory = directory
        @storage_path = directory
        @current_session = session_id || Time.now.strftime("%Y%m%d_%H%M%S")
        @current_file = nil

        FileUtils.mkdir_p(@directory) unless Dir.exist?(@directory)
      end

      # Store an event to disk
      # @param event [EventSystem::Event] The event to store
      # @return [void]
      def store(event)
        ensure_file_open
        @current_file.puts(event.to_json)
        @current_file.flush # Ensure data is written immediately
      end

      # Query for events based on options
      # This implementation loads the session and filters in memory
      # For more advanced querying needs, consider using a database
      # @param options [Hash] Query options
      #   - type: [String] Filter by event type
      #   - start_time: [Time] Filter events after this time
      #   - end_time: [Time] Filter events before this time
      #   - session_id: [String] Filter by session ID
      #   - limit: [Integer] Limit number of results
      # @return [Array<EventSystem::Event>] Matching events
      def query(options = {})
        session_id = options[:session_id] || @current_session
        events = load_session(session_id)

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
        events = []

        # Try different filename patterns for backward compatibility
        filename = find_session_file(session_id)
        return [] unless filename && File.exist?(filename)

        File.open(filename, "r") do |file|
          file.each_line do |line|
            next if line.strip.empty?

            begin
              events << EventSystem::Event.from_json(line)
            rescue JSON::ParserError => e
              # Skip malformed lines but log the error
              warn "Skipping malformed event line: #{e.message}"
            end
          end
        end

        events
      end

      # List available sessions
      # @return [Array<String>] List of session IDs
      def list_sessions
        Dir.glob(File.join(@directory, "events_*.jsonl")).map do |file|
          File.basename(file).gsub(/^events_/, "").gsub(/\.jsonl$/, "")
        end.sort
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
        close_current_file
        @current_session = session_id
      end

      # Create a new session
      # @param session_id [String, nil] Optional session ID, defaults to timestamp
      # @return [String] The new session ID
      def create_session(session_id = nil)
        close_current_file
        @current_session = session_id || Time.now.strftime("%Y%m%d_%H%M%S")
        @current_session
      end

      # Close the file handle
      # @return [void]
      def close
        close_current_file
      end

      # Get storage statistics
      # @return [Hash] Storage statistics
      def stats
        super.merge(
          directory: @directory,
          current_session_file: current_session_file,
          total_sessions: list_sessions.length
        )
      end

      private

      # Ensure the file is open for writing
      # @return [void]
      def ensure_file_open
        return if @current_file && !@current_file.closed?

        @current_file = File.open(current_session_file, "a")
      end

      # Get the current session file path
      # @return [String] Path to the current session file
      def current_session_file
        File.join(@directory, "events_#{@current_session}.jsonl")
      end

      # Close the current file if it's open
      # @return [void]
      def close_current_file
        @current_file&.close
        @current_file = nil
      end

      # Find the session file using different naming patterns
      # @param session_id [String] The session ID to find
      # @return [String, nil] Path to the session file or nil if not found
      def find_session_file(session_id)
        # Try with events_ prefix first
        filename = File.join(@directory, "events_#{session_id}.jsonl")
        return filename if File.exist?(filename)

        # Try without events_ prefix for backward compatibility
        filename = File.join(@directory, "#{session_id}.jsonl")
        return filename if File.exist?(filename)

        nil
      end
    end
  end
end
