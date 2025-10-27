# frozen_string_literal: true

require 'bundler/setup'
require 'event_system'
require 'rspec'
require 'tempfile'
require 'fileutils'

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = '.rspec_status'

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  # Clean up temporary files after each test
  config.after(:each) do
    # Clean up any temporary files created during tests
    if defined?(@temp_dir) && @temp_dir && Dir.exist?(@temp_dir)
      FileUtils.rm_rf(@temp_dir)
    end
  end

  # Helper method to create a temporary directory for file storage tests
  config.before(:each) do
    @temp_dir = Dir.mktmpdir('event_system_test')
  end
end

# Helper methods for testing
module EventSystemTestHelpers
  def create_test_event(type = :test_event, source = 'TestSource', data = {})
    EventSystem::Event.new(type, source, data)
  end

  def create_test_manager(storage_type = :memory, options = {})
    config = {
      storage_type: storage_type,
      storage_options: options
    }
    EventSystem.create_manager(config)
  end

  def create_file_manager(temp_dir = nil)
    temp_dir ||= @temp_dir
    create_test_manager(:file, { directory: temp_dir })
  end

  def create_test_subscriber(name = 'TestSubscriber')
    Class.new do
      include EventSystem::EventSubscriber
      attr_reader :name, :events_received

      def initialize(name)
        @name = name
        @events_received = []
      end

      def handle_event(event)
        @events_received << event
      end

      def handles_event_type?(event_type)
        true
      end

      def event_priority
        0
      end
    end.new(name)
  end
end

RSpec.configure do |config|
  config.include EventSystemTestHelpers
end
