# frozen_string_literal: true

require 'spec_helper'

RSpec.describe EventSystem::Event do
  describe '#initialize' do
    it 'creates an event with minimal parameters' do
      event = EventSystem::Event.new(:test_type)
      expect(event.type).to eq('test_type')
      expect(event.source).to be_nil
      expect(event.data).to eq({})
      expect(event.id).to be_a(String)
      expect(event.timestamp).to be_a(Time)
    end

    it 'creates an event with all parameters' do
      source = 'TestSource'
      data = { key: 'value' }
      id = 'test-id-123'
      timestamp = Time.now

      event = EventSystem::Event.new(:test_type, source, data, id, timestamp)
      expect(event.type).to eq('test_type')
      expect(event.source).to eq(source)
      expect(event.data).to eq(data)
      expect(event.id).to eq(id)
      expect(event.timestamp).to eq(timestamp.utc)
    end

    it 'generates UUID when no ID provided' do
      event = EventSystem::Event.new(:test_type)
      expect(event.id).to match(/\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i)
    end

    it 'uses current time when no timestamp provided' do
      before = Time.now
      event = EventSystem::Event.new(:test_type)
      after = Time.now
      expect(event.timestamp).to be_between(before.utc, after.utc)
    end

    it 'converts type to string' do
      event = EventSystem::Event.new(:symbol_type)
      expect(event.type).to eq('symbol_type')
    end

    it 'parses string timestamp' do
      timestamp_str = '2023-01-01T12:00:00Z'
      event = EventSystem::Event.new(:test_type, nil, {}, nil, timestamp_str)
      expect(event.timestamp).to eq(Time.parse(timestamp_str).utc)
    end
  end

  describe '#to_s' do
    it 'returns human-readable string representation' do
      event = EventSystem::Event.new(:test_type, 'TestSource', { key: 'value' })
      expect(event.to_s).to include('test_type')
      expect(event.to_s).to include('key')
      expect(event.to_s).to include('value')
    end
  end

  describe '#to_h' do
    it 'returns hash representation' do
      event = EventSystem::Event.new(:test_type, 'TestSource', { key: 'value' })
      hash = event.to_h
      
      expect(hash[:id]).to eq(event.id)
      expect(hash[:type]).to eq('test_type')
      expect(hash[:source]).to eq('TestSource')
      expect(hash[:data]).to eq({ key: 'value' })
      expect(hash[:timestamp]).to eq(event.timestamp.iso8601(3))
    end
  end

  describe '#to_json' do
    it 'returns JSON representation' do
      event = EventSystem::Event.new(:test_type, 'TestSource', { key: 'value' })
      json = event.to_json
      
      expect { JSON.parse(json) }.not_to raise_error
      parsed = JSON.parse(json, symbolize_names: true)
      expect(parsed[:type]).to eq('test_type')
      expect(parsed[:source]).to eq('TestSource')
    end
  end

  describe '.from_json' do
    it 'reconstructs event from JSON' do
      original_event = EventSystem::Event.new(:test_type, 'TestSource', { key: 'value' })
      json = original_event.to_json
      reconstructed = EventSystem::Event.from_json(json)
      
      expect(reconstructed.id).to eq(original_event.id)
      expect(reconstructed.type).to eq(original_event.type)
      expect(reconstructed.source).to eq(original_event.source)
      expect(reconstructed.data).to eq(original_event.data)
      # Timestamps may have slight precision differences due to JSON serialization
      expect(reconstructed.timestamp.to_f).to be_within(0.001).of(original_event.timestamp.to_f)
    end

    it 'handles JSON with missing optional fields' do
      json = '{"type":"test_type","source":"TestSource","timestamp":"2023-01-01T12:00:00.000Z","id":"test-id"}'
      event = EventSystem::Event.from_json(json)
      
      expect(event.type).to eq('test_type')
      expect(event.source).to eq('TestSource')
      expect(event.data).to eq({})
      expect(event.id).to eq('test-id')
    end
  end

  describe '#==' do
    it 'compares events by ID' do
      event1 = EventSystem::Event.new(:test_type, nil, {}, 'same-id')
      event2 = EventSystem::Event.new(:different_type, 'different_source', { different: 'data' }, 'same-id')
      
      expect(event1).to eq(event2)
    end

    it 'returns false for different IDs' do
      event1 = EventSystem::Event.new(:test_type, nil, {}, 'id1')
      event2 = EventSystem::Event.new(:test_type, nil, {}, 'id2')
      
      expect(event1).not_to eq(event2)
    end

    it 'returns false for non-event objects' do
      event = EventSystem::Event.new(:test_type)
      expect(event).not_to eq('not an event')
    end
  end

  describe '#hash' do
    it 'returns hash based on ID' do
      event1 = EventSystem::Event.new(:test_type, nil, {}, 'same-id')
      event2 = EventSystem::Event.new(:different_type, nil, {}, 'same-id')
      
      expect(event1.hash).to eq(event2.hash)
    end
  end

  describe '#type?' do
    it 'checks if event matches type' do
      event = EventSystem::Event.new(:test_type)
      expect(event.type?('test_type')).to be true
      expect(event.type?(:test_type)).to be true
      expect(event.type?('different_type')).to be false
    end
  end

  describe '#source_to_string' do
    it 'converts nil source to string' do
      event = EventSystem::Event.new(:test_type, nil)
      expect(event.source_to_string).to eq('unknown')
    end

    it 'returns string source as-is' do
      event = EventSystem::Event.new(:test_type, 'TestSource')
      expect(event.source_to_string).to eq('TestSource')
    end

    it 'converts object source to string' do
      source_obj = double('SourceObject', to_s: 'ObjectString')
      event = EventSystem::Event.new(:test_type, source_obj)
      expect(event.source_to_string).to eq('ObjectString')
    end
  end

  describe 'serialization safety' do
    it 'handles non-serializable objects in data' do
      non_serializable = Object.new
      event = EventSystem::Event.new(:test_type, nil, { obj: non_serializable })
      
      expect { event.to_json }.not_to raise_error
      json = event.to_json
      parsed = JSON.parse(json)
      expect(parsed['data']['obj']).to include('Object')
    end

    it 'handles nested hashes and arrays' do
      data = {
        hash: { nested: 'value' },
        array: [1, 2, { nested: 'value' }]
      }
      event = EventSystem::Event.new(:test_type, nil, data)
      
      expect { event.to_json }.not_to raise_error
      reconstructed = EventSystem::Event.from_json(event.to_json)
      expect(reconstructed.data).to eq(data)
    end
  end
end
