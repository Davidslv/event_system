# frozen_string_literal: true

require 'spec_helper'

RSpec.describe EventSystem::EventSubscriber do
  let(:subscriber_class) do
    Class.new do
      include EventSystem::EventSubscriber
      
      attr_reader :events_handled
      
      def initialize
        @events_handled = []
      end
      
      def handle_event(event)
        @events_handled << event
      end
    end
  end

  let(:subscriber) { subscriber_class.new }

  describe '#handle_event' do
    it 'raises NotImplementedError when not implemented' do
      abstract_subscriber = Class.new do
        include EventSystem::EventSubscriber
      end.new

      event = create_test_event(:test_type)
      expect { abstract_subscriber.handle_event(event) }.to raise_error(NotImplementedError)
    end

    it 'handles events when implemented' do
      event = create_test_event(:test_type)
      subscriber.handle_event(event)
      
      expect(subscriber.events_handled).to include(event)
    end
  end

  describe '#handles_event_type?' do
    it 'returns true by default for all event types' do
      expect(subscriber.handles_event_type?('any_type')).to be true
      expect(subscriber.handles_event_type?('another_type')).to be true
    end

    it 'can be overridden for filtering' do
      filtered_subscriber = Class.new do
        include EventSystem::EventSubscriber
        
        def handle_event(event)
          # Implementation not needed for this test
        end
        
        def handles_event_type?(event_type)
          event_type == 'allowed_type'
        end
      end.new

      expect(filtered_subscriber.handles_event_type?('allowed_type')).to be true
      expect(filtered_subscriber.handles_event_type?('blocked_type')).to be false
    end
  end

  describe '#event_priority' do
    it 'returns 0 by default' do
      expect(subscriber.event_priority).to eq(0)
    end

    it 'can be overridden for custom priority' do
      priority_subscriber = Class.new do
        include EventSystem::EventSubscriber
        
        def handle_event(event)
          # Implementation not needed for this test
        end
        
        def event_priority
          5
        end
      end.new

      expect(priority_subscriber.event_priority).to eq(5)
    end
  end

  describe 'integration with EventManager' do
    it 'works with EventManager subscription' do
      manager = create_test_manager
      manager.subscribe(:test_event, subscriber)
      
      event = create_test_event(:test_event)
      manager.publish(event)
      
      expect(subscriber.events_handled).to include(event)
    end

    it 'respects event type filtering' do
      filtered_subscriber = Class.new do
        include EventSystem::EventSubscriber
        
        attr_reader :events_handled
        
        def initialize
          @events_handled = []
        end
        
        def handle_event(event)
          @events_handled << event
        end
        
        def handles_event_type?(event_type)
          event_type == 'allowed_event'
        end
      end.new

      manager = create_test_manager
      manager.subscribe(:allowed_event, filtered_subscriber)
      manager.subscribe(:blocked_event, filtered_subscriber)
      
      allowed_event = create_test_event(:allowed_event)
      blocked_event = create_test_event(:blocked_event)
      
      manager.publish(allowed_event)
      manager.publish(blocked_event)
      
      expect(filtered_subscriber.events_handled).to include(allowed_event)
      expect(filtered_subscriber.events_handled).not_to include(blocked_event)
    end

    it 'respects priority ordering' do
      high_priority_subscriber = Class.new do
        include EventSystem::EventSubscriber
        
        attr_reader :events_handled
        
        def initialize
          @events_handled = []
        end
        
        def handle_event(event)
          @events_handled << "high_#{event.type}"
        end
        
        def event_priority
          1
        end
      end.new

      low_priority_subscriber = Class.new do
        include EventSystem::EventSubscriber
        
        attr_reader :events_handled
        
        def initialize
          @events_handled = []
        end
        
        def handle_event(event)
          @events_handled << "low_#{event.type}"
        end
        
        def event_priority
          10
        end
      end.new

      manager = create_test_manager
      manager.subscribe(:test_event, high_priority_subscriber)
      manager.subscribe(:test_event, low_priority_subscriber)
      
      event = create_test_event(:test_event)
      manager.publish(event)
      
      # Both should receive the event (priority affects order, not filtering)
      expect(high_priority_subscriber.events_handled).to include('high_test_event')
      expect(low_priority_subscriber.events_handled).to include('low_test_event')
    end
  end

  describe 'real-world examples' do
    it 'demonstrates logging subscriber' do
      class LoggingSubscriber
        include EventSystem::EventSubscriber
        
        attr_reader :logged_events
        
        def initialize
          @logged_events = []
        end
        
        def handle_event(event)
          @logged_events << "[#{event.timestamp}] #{event.type}: #{event.data}"
        end
        
        def handles_event_type?(event_type)
          # Log all events
          true
        end
      end

      logger = LoggingSubscriber.new
      manager = create_test_manager
      manager.subscribe_all(logger)
      
      manager.publish_event(:user_login, 'AuthService', { user_id: 123 })
      manager.publish_event(:order_created, 'OrderService', { order_id: 456 })
      
      expect(logger.logged_events.length).to eq(2)
      expect(logger.logged_events.first).to include('user_login')
      expect(logger.logged_events.last).to include('order_created')
    end

    it 'demonstrates metrics subscriber' do
      class MetricsSubscriber
        include EventSystem::EventSubscriber
        
        attr_reader :metrics
        
        def initialize
          @metrics = Hash.new(0)
        end
        
        def handle_event(event)
          @metrics[event.type] += 1
        end
        
        def handles_event_type?(event_type)
          # Track all events
          true
        end
      end

      metrics = MetricsSubscriber.new
      manager = create_test_manager
      manager.subscribe_all(metrics)
      
      manager.publish_event(:user_login, 'AuthService', {})
      manager.publish_event(:user_login, 'AuthService', {})
      manager.publish_event(:order_created, 'OrderService', {})
      
      expect(metrics.metrics['user_login']).to eq(2)
      expect(metrics.metrics['order_created']).to eq(1)
    end

    it 'demonstrates notification subscriber' do
      class NotificationSubscriber
        include EventSystem::EventSubscriber
        
        attr_reader :notifications_sent
        
        def initialize
          @notifications_sent = []
        end
        
        def handle_event(event)
          case event.type
          when 'user_registered'
            send_welcome_email(event.data[:user_id])
          when 'order_shipped'
            send_shipping_notification(event.data[:order_id])
          end
        end
        
        def handles_event_type?(event_type)
          ['user_registered', 'order_shipped'].include?(event_type)
        end
        
        private
        
        def send_welcome_email(user_id)
          @notifications_sent << "Welcome email sent to user #{user_id}"
        end
        
        def send_shipping_notification(order_id)
          @notifications_sent << "Shipping notification sent for order #{order_id}"
        end
      end

      notifier = NotificationSubscriber.new
      manager = create_test_manager
      manager.subscribe(:user_registered, notifier)
      manager.subscribe(:order_shipped, notifier)
      
      manager.publish_event(:user_registered, 'UserService', { user_id: 123 })
      manager.publish_event(:order_shipped, 'OrderService', { order_id: 456 })
      manager.publish_event(:user_login, 'AuthService', {}) # Should be ignored
      
      expect(notifier.notifications_sent.length).to eq(2)
      expect(notifier.notifications_sent).to include('Welcome email sent to user 123')
      expect(notifier.notifications_sent).to include('Shipping notification sent for order 456')
    end
  end
end
