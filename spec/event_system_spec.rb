# frozen_string_literal: true

require 'spec_helper'

RSpec.describe EventSystem do
  describe '.version' do
    it 'returns the current version' do
      expect(EventSystem.version).to eq('0.1.0')
    end
  end

  describe '.create_manager' do
    it 'creates a manager with default configuration' do
      manager = EventSystem.create_manager
      expect(manager).to be_a(EventSystem::EventManager)
      expect(manager.config.storage_type).to eq(:memory)
    end

    it 'creates a manager with custom configuration hash' do
      config = { storage_type: :file, storage_options: { directory: 'test_logs' } }
      manager = EventSystem.create_manager(config)
      expect(manager.config.storage_type).to eq(:file)
      expect(manager.config.storage_options[:directory]).to eq('test_logs')
    end

    it 'creates a manager with Configuration object' do
      config = EventSystem::Configuration.new
      config.storage_type = :file
      manager = EventSystem.create_manager(config)
      expect(manager.config).to eq(config)
    end
  end

  describe '.create_event' do
    it 'creates an event with type only' do
      event = EventSystem.create_event(:test_type)
      expect(event).to be_a(EventSystem::Event)
      expect(event.type).to eq('test_type')
      expect(event.source).to be_nil
      expect(event.data).to eq({})
    end

    it 'creates an event with type and source' do
      event = EventSystem.create_event(:test_type, 'TestSource')
      expect(event.type).to eq('test_type')
      expect(event.source).to eq('TestSource')
    end

    it 'creates an event with all parameters' do
      data = { key: 'value' }
      event = EventSystem.create_event(:test_type, 'TestSource', data)
      expect(event.type).to eq('test_type')
      expect(event.source).to eq('TestSource')
      expect(event.data).to eq(data)
    end
  end
end
