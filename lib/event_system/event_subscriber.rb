# frozen_string_literal: true

module EventSystem
  # Interface for components that respond to events
  # Classes including this module must implement the handle_event method
  module EventSubscriber
    # Handle an event that this subscriber is interested in
    # @param event [EventSystem::Event] The event to handle
    # @return [void]
    def handle_event(event)
      raise NotImplementedError, "#{self.class} must implement handle_event(event)"
    end

    # Check if this subscriber is interested in a specific event type
    # Override this method to provide filtering logic
    # @param event_type [String] The event type to check
    # @return [Boolean] True if this subscriber handles the event type
    def handles_event_type?(event_type)
      true # Default: handle all event types
    end

    # Get the priority for this subscriber (lower numbers = higher priority)
    # Override this method to control event handling order
    # @return [Integer] Priority level (default: 0)
    def event_priority
      0
    end
  end
end
