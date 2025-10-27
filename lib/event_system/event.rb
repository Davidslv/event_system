# frozen_string_literal: true

require 'json'
require 'time'
require 'securerandom'

module EventSystem
  # Base class for all events in the system
  # Provides unique ID generation, timestamp handling, and serialization
  class Event
    attr_reader :id, :timestamp, :source, :type, :data

    # Initialize a new event
    # @param type [String, Symbol] The event type identifier
    # @param source [Object] The source/originator of the event
    # @param data [Hash] Additional event data
    # @param id [String, nil] Optional event ID, generated if not provided
    # @param timestamp [Time, String, nil] Optional timestamp, current time if not provided
    def initialize(type, source = nil, data = {}, id = nil, timestamp = nil)
      @id = id || SecureRandom.uuid
      @type = type.to_s
      @source = source
      @data = data
      @timestamp = parse_timestamp(timestamp)
    end

    # String representation of the event
    # @return [String] Human-readable event string
    def to_s
      "[#{@timestamp}] #{@type}: #{@data.inspect}"
    end

    # Hash representation of the event
    # @return [Hash] Event data as a hash
    def to_h
      {
        id: @id,
        type: @type,
        source: source_to_string,
        timestamp: @timestamp.iso8601(3),
        data: safe_serialize(@data)
      }
    end

    # JSON representation of the event
    # @return [String] Event data as a JSON string
    def to_json(*_args)
      to_h.to_json
    end

    # Create an event from its JSON representation
    # @param json [String] JSON representation of an event
    # @return [Event] Reconstructed event
    def self.from_json(json)
      data = JSON.parse(json, symbolize_names: true)

      new(
        data[:type],
        data[:source],
        data[:data] || {},
        data[:id],
        data[:timestamp]
      )
    end

    # Check if two events are equal (by ID)
    # @param other [Event] The other event to compare
    # @return [Boolean] True if events have the same ID
    def ==(other)
      other.is_a?(Event) && @id == other.id
    end

    # Hash code for the event (based on ID)
    # @return [Integer] Hash code
    def hash
      @id.hash
    end

    # Check if the event is of a specific type
    # @param event_type [String, Symbol] The event type to check
    # @return [Boolean] True if the event matches the type
    def type?(event_type)
      @type == event_type.to_s
    end

    # Convert source to string representation
    # @return [String] String representation of the source
    def source_to_string
      case @source
      when nil
        'unknown'
      when String
        @source
      else
        @source.to_s
      end
    end

    private

    # Parse timestamp from various formats
    # @param timestamp [Time, String, nil] The timestamp to parse
    # @return [Time] Parsed timestamp
    def parse_timestamp(timestamp)
      case timestamp
      when Time
        timestamp.utc
      when String
        Time.parse(timestamp).utc
      when nil
        Time.now.utc
      else
        raise ArgumentError, "Invalid timestamp type: #{timestamp.class}"
      end
    end

    # Safely serialize data by handling non-serializable objects
    # @param value [Object] The value to serialize
    # @return [Object] A serializable version of the value
    def safe_serialize(value)
      case value
      when Hash
        value.each_with_object({}) do |(k, v), h|
          h[k] = safe_serialize(v)
        end
      when Array
        value.map { |v| safe_serialize(v) }
      when Numeric, String, true, false, nil
        value
      else
        # For complex objects, convert to string representation
        value.to_s
      end
    rescue
      # If any error occurs during serialization, return a safe fallback
      "#<#{value.class} - non-serializable>"
    end
  end
end
