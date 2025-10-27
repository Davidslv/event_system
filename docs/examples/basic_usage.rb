#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative '../lib/event_system'

puts "EventSystem Basic Usage Example"
puts "==============================="

# Create an event manager with file storage
config = {
  storage_type: :file,
  storage_options: { directory: 'example_logs' }
}
manager = EventSystem.create_manager(config)

# Create a simple subscriber
class ExampleSubscriber
  include EventSystem::EventSubscriber
  
  def initialize(name)
    @name = name
  end
  
  def handle_event(event)
    puts "[#{@name}] Received: #{event.type} - #{event.data}"
  end
end

# Create subscribers
subscriber1 = ExampleSubscriber.new("Subscriber 1")
subscriber2 = ExampleSubscriber.new("Subscriber 2")

# Subscribe to events
manager.subscribe(:user_created, subscriber1)
manager.subscribe(:order_placed, subscriber2)
manager.subscribe_all(subscriber1) # This will receive all events

# Publish some events
puts "\nPublishing events..."
manager.publish_event(:user_created, "UserService", { user_id: 123, name: "John Doe" })
manager.publish_event(:order_placed, "OrderService", { order_id: 456, amount: 99.99 })
manager.publish_event(:payment_received, "PaymentService", { payment_id: 789, amount: 99.99 })

# Query events
puts "\nQuerying events..."
orders = manager.query_events(type: 'order_placed')
puts "Found #{orders.length} order events"

# Generate timeline visualization
puts "\nGenerating timeline visualization..."
generator = EventSystem::Visualization::TimelineGenerator.new(manager.storage)
timeline_file = generator.generate_timeline(nil, 'example_timeline.html')
puts "Timeline saved to: #{timeline_file}"

# Show statistics
puts "\nEvent System Statistics:"
stats = manager.stats
puts "Storage type: #{stats[:storage][:type]}"
puts "Total sessions: #{stats[:storage][:sessions]}"
puts "Subscribers: #{stats[:subscribers].values.sum}"

# Clean up
manager.close
puts "\nExample completed!"
