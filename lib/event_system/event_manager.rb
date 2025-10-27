# frozen_string_literal: true

require_relative 'event'
require_relative 'event_subscriber'
require_relative 'configuration'
require_relative 'storage/base'
require_relative 'storage/memory_store'
require_relative 'storage/file_store'

module EventSystem
  # Central event management class that handles event publication and subscription
  # Provides a complete event-driven architecture with pluggable storage backends
  class EventManager
    attr_reader :config, :storage

    # Initialize a new event manager
    # @param config [EventSystem::Configuration, Hash, nil] Configuration object, hash, or nil for defaults
    def initialize(config = nil)
      @config = case config
                when Configuration
                  config
                when Hash
                  Configuration.new.tap do |c|
                    c.storage_type = config[:storage_type] || :memory
                    c.storage_options = config[:storage_options] || {}
                    c.logger = config[:logger]
                    c.session_id = config[:session_id]
                    c.auto_flush = config[:auto_flush] != false
                  end
                else
                  Configuration.new
                end

      @subscribers = Hash.new { |h, k| h[k] = [] }
      @storage = @config.create_storage
      @logger = @config.logger

      @logger.info("EventSystem initialized with #{@config.storage_type} storage")
    end

    # Subscribe to events of a specific type
    # @param event_type [String, Symbol] The event type to subscribe to
    # @param subscriber [Object] The subscriber that will handle the events
    # @return [void]
    def subscribe(event_type, subscriber)
      event_type = event_type.to_s
      @subscribers[event_type] << subscriber
      @logger.debug("Subscribed #{subscriber.class} to #{event_type}")
    end

    # Unsubscribe from events of a specific type
    # @param event_type [String, Symbol] The event type to unsubscribe from
    # @param subscriber [Object] The subscriber to remove
    # @return [void]
    def unsubscribe(event_type, subscriber)
      event_type = event_type.to_s
      @subscribers[event_type].delete(subscriber)
      @logger.debug("Unsubscribed #{subscriber.class} from #{event_type}")
    end

    # Subscribe to all event types
    # @param subscriber [Object] The subscriber that will handle all events
    # @return [void]
    def subscribe_all(subscriber)
      @subscribers[:all] << subscriber
      @logger.debug("Subscribed #{subscriber.class} to all events")
    end

    # Unsubscribe from all event types
    # @param subscriber [Object] The subscriber to remove
    # @return [void]
    def unsubscribe_all(subscriber)
      @subscribers[:all].delete(subscriber)
      @logger.debug("Unsubscribed #{subscriber.class} from all events")
    end

    # Publish an event to all subscribers
    # @param event [EventSystem::Event] The event to publish
    # @return [void]
    def publish(event)
      @logger.debug("Publishing event: #{event}")

      # Store the event if storage is configured
      @storage&.store(event)

      # Deliver to type-specific subscribers
      deliver_to_subscribers(event.type, event)

      # Deliver to universal subscribers
      deliver_to_subscribers(:all, event)
    end

    # Create and publish an event in one step
    # @param type [String, Symbol] The event type
    # @param source [Object] The source of the event
    # @param data [Hash] Additional event data
    # @return [EventSystem::Event] The published event
    def publish_event(type, source = nil, data = {})
      @logger.debug("Publishing event: #{type}, source: #{source}, data: #{data}")
      event = Event.new(type, source, data)
      publish(event)
      event
    end

    # Query for events based on options
    # @param options [Hash] Query options
    # @return [Array<EventSystem::Event>] Matching events
    def query_events(options = {})
      @storage&.query(options) || []
    end

    # Get the current session ID
    # @return [String, nil] The current session ID, or nil if no event store
    def current_session
      @storage&.current_session
    end

    # Switch to a different session
    # @param session_id [String] The session ID to switch to
    # @return [void]
    def switch_session(session_id)
      @storage&.switch_session(session_id)
      @logger.info("Switched to session: #{session_id}")
    end

    # Create a new session
    # @param session_id [String, nil] Optional session ID, defaults to timestamp
    # @return [String] The new session ID
    def create_session(session_id = nil)
      session_id = @storage&.create_session(session_id) || session_id || Time.now.strftime("%Y%m%d_%H%M%S")
      @logger.info("Created new session: #{session_id}")
      session_id
    end

    # Get statistics about the event system
    # @return [Hash] Statistics about the event system
    def stats
      {
        subscribers: @subscribers.transform_values(&:length),
        storage: @storage&.stats || {},
        config: @config.to_h
      }
    end

    # Close the event manager and release resources
    # @return [void]
    def close
      @storage&.close
      @logger.info("EventSystem closed")
    end

    # Check if the event manager is ready for use
    # @return [Boolean] True if ready
    def ready?
      @storage&.available? || false
    end

    private

    # Deliver an event to subscribers of a specific type
    # @param event_type [String] The event type
    # @param event [EventSystem::Event] The event to deliver
    # @return [void]
    def deliver_to_subscribers(event_type, event)
      subscribers = @subscribers[event_type] || []
      
      # Sort subscribers by priority if they support it
      sorted_subscribers = subscribers.sort_by do |subscriber|
        if subscriber.respond_to?(:event_priority)
          subscriber.event_priority
        else
          0
        end
      end

      sorted_subscribers.each do |subscriber|
        begin
          # Check if subscriber handles this event type
          if subscriber.respond_to?(:handles_event_type?) && !subscriber.handles_event_type?(event_type)
            next
          end

          subscriber.handle_event(event)
        rescue => e
          @logger.error("Error in subscriber #{subscriber.class} handling #{event_type}: #{e.message}")
          @logger.error(e.backtrace.join("\n"))
        end
      end
    end
  end
end
