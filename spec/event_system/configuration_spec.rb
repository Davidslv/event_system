# frozen_string_literal: true

require 'spec_helper'

RSpec.describe EventSystem::Configuration do
  let(:config) { EventSystem::Configuration.new }

  describe '#initialize' do
    it 'sets default values' do
      expect(config.storage_type).to eq(:memory)
      expect(config.storage_options).to eq({})
      expect(config.logger).to be_a(Logger) # Logger is created on first access
      expect(config.session_id).to be_a(String) # Session ID is generated on first access
      expect(config.auto_flush).to be true
    end
  end

  describe '#storage_class' do
    it 'returns MemoryStore for memory type' do
      config.storage_type = :memory
      expect(config.storage_class).to eq(EventSystem::Storage::MemoryStore)
    end

    it 'returns FileStore for file type' do
      config.storage_type = :file
      expect(config.storage_class).to eq(EventSystem::Storage::FileStore)
    end

    it 'raises error for unknown storage type' do
      config.storage_type = :unknown
      expect { config.storage_class }.to raise_error(ArgumentError, /Unknown storage type/)
    end
  end

  describe '#create_storage' do
    it 'creates MemoryStore with session_id' do
      config.storage_type = :memory
      config.session_id = 'test_session'
      
      storage = config.create_storage
      expect(storage).to be_a(EventSystem::Storage::MemoryStore)
      expect(storage.current_session).to eq('test_session')
    end

    it 'creates FileStore with directory and session_id' do
      config.storage_type = :file
      config.storage_options = { directory: 'test_logs' }
      config.session_id = 'test_session'
      
      storage = config.create_storage
      expect(storage).to be_a(EventSystem::Storage::FileStore)
      expect(storage.current_session).to eq('test_session')
    end

    it 'uses default directory for file storage' do
      config.storage_type = :file
      storage = config.create_storage
      expect(storage).to be_a(EventSystem::Storage::FileStore)
    end
  end

  describe '#logger' do
    it 'creates default logger when none set' do
      logger = config.logger
      expect(logger).to be_a(Logger)
      expect(logger.level).to eq(Logger::INFO)
    end

    it 'returns set logger' do
      custom_logger = Logger.new(StringIO.new)
      config.logger = custom_logger
      expect(config.logger).to eq(custom_logger)
    end
  end

  describe '#session_id' do
    it 'generates timestamp-based session ID when none set' do
      session_id = config.session_id
      expect(session_id).to match(/\d{8}_\d{6}/)
    end

    it 'returns set session ID' do
      config.session_id = 'custom_session'
      expect(config.session_id).to eq('custom_session')
    end
  end

  describe '#reset!' do
    it 'resets to default values' do
      config.storage_type = :file
      config.storage_options = { directory: 'test' }
      config.logger = Logger.new(StringIO.new)
      config.session_id = 'test_session'
      config.auto_flush = false

      config.reset!

      expect(config.storage_type).to eq(:memory)
      expect(config.storage_options).to eq({})
      expect(config.logger).to be_a(Logger) # Logger is recreated on first access
      expect(config.session_id).to be_a(String) # Session ID is generated on first access
      expect(config.auto_flush).to be true
    end
  end

  describe '#valid?' do
    it 'returns true for valid memory configuration' do
      config.storage_type = :memory
      expect(config.valid?).to be true
    end

    it 'returns true for valid file configuration with directory' do
      config.storage_type = :file
      config.storage_options = { directory: 'test_logs' }
      expect(config.valid?).to be true
    end

    it 'returns false for file configuration without directory' do
      config.storage_type = :file
      config.storage_options = {}
      expect(config.valid?).to be false
    end

    it 'returns false for file configuration with empty directory' do
      config.storage_type = :file
      config.storage_options = { directory: '' }
      expect(config.valid?).to be false
    end

    it 'returns false for unknown storage type' do
      config.storage_type = :unknown
      expect(config.valid?).to be false
    end

    it 'returns false for nil storage options' do
      config.storage_type = :memory
      config.storage_options = nil
      expect(config.valid?).to be false
    end

    it 'handles string keys in storage options' do
      config.storage_type = :file
      config.storage_options = { 'directory' => 'test_logs' }
      expect(config.valid?).to be true
    end
  end

  describe '#to_h' do
    it 'returns configuration as hash' do
      config.storage_type = :file
      config.storage_options = { directory: 'test' }
      config.session_id = 'test_session'
      config.auto_flush = false

      hash = config.to_h
      expect(hash[:storage_type]).to eq(:file)
      expect(hash[:storage_options]).to eq({ directory: 'test' })
      expect(hash[:session_id]).to eq('test_session')
      expect(hash[:auto_flush]).to be false
    end
  end

  describe 'storage constructor args' do
    it 'returns correct args for memory storage' do
      config.storage_type = :memory
      config.session_id = 'test_session'
      
      args = config.send(:storage_constructor_args)
      expect(args).to eq(['test_session'])
    end

    it 'returns correct args for file storage' do
      config.storage_type = :file
      config.storage_options = { directory: 'test_logs' }
      config.session_id = 'test_session'
      
      args = config.send(:storage_constructor_args)
      expect(args).to eq(['test_logs', 'test_session'])
    end

    it 'uses default directory for file storage' do
      config.storage_type = :file
      config.storage_options = {}
      
      args = config.send(:storage_constructor_args)
      expect(args).to eq(['event_logs', nil])
    end

    it 'handles string keys in storage options' do
      config.storage_type = :file
      config.storage_options = { 'directory' => 'test_logs' }
      
      args = config.send(:storage_constructor_args)
      expect(args).to eq(['test_logs', nil])
    end
  end
end
