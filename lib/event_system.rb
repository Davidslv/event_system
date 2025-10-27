# frozen_string_literal: true

require_relative "event_system/version"
require_relative "event_system/event"
require_relative "event_system/event_subscriber"
require_relative "event_system/configuration"
require_relative "event_system/event_manager"
require_relative "event_system/storage/base"
require_relative "event_system/storage/memory_store"
require_relative "event_system/storage/file_store"
require_relative "event_system/visualization/timeline_generator"

module EventSystem
  class Error < StandardError; end

  # Create a new event manager with default configuration
  # @param config [Hash, EventSystem::Configuration, nil] Configuration options
  # @return [EventSystem::EventManager] A new event manager instance
  def self.create_manager(config = nil)
    EventManager.new(config)
  end

  # Create a new event
  # @param type [String, Symbol] The event type
  # @param source [Object] The event source
  # @param data [Hash] Event data
  # @return [EventSystem::Event] A new event instance
  def self.create_event(type, source = nil, data = {})
    Event.new(type, source, data)
  end

  # Get the current version
  # @return [String] The current version
  def self.version
    VERSION
  end
end
