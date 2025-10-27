# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'time'

module EventSystem
  module Visualization
    # A utility class for generating HTML timeline visualizations of events
    class TimelineGenerator
      attr_reader :storage

      # Initialize a new timeline generator
      # @param storage [EventSystem::Storage::Base] The storage to read events from
      def initialize(storage)
        @storage = storage
      end

      # Generates HTML timeline visualization for a session
      # @param session_id [String, nil] The session ID to visualize, or latest if nil
      # @param output_file [String, nil] The HTML file path to write, or auto-generated if nil
      # @return [String, nil] The path to the generated HTML file, or nil if no events
      def generate_timeline(session_id = nil, output_file = nil)
        session_id ||= latest_session_id
        output_file ||= "event_timeline_#{session_id}.html"

        events = @storage.load_session(session_id)
        return nil if events.empty?

        html = generate_html(events, session_id)

        FileUtils.mkdir_p('event_visualizations')
        output_path = File.join('event_visualizations', output_file)
        File.write(output_path, html)

        output_path
      end

      # Find the most recent session ID
      # @return [String, nil] The latest session ID, or nil if no sessions
      def latest_session_id
        sessions = @storage.list_sessions
        return nil if sessions.empty?

        sessions.sort.last
      end

      # Generate a summary of events by type
      # @param session_id [String, nil] The session ID to analyze, or latest if nil
      # @return [Hash] Summary statistics by event type
      def event_summary(session_id = nil)
        session_id ||= latest_session_id
        events = @storage.load_session(session_id)

        summary = Hash.new(0)
        events.each do |event|
          summary[event.type] += 1
        end

        summary
      end

      # Generate a timeline data structure (for custom visualizations)
      # @param session_id [String, nil] The session ID to analyze, or latest if nil
      # @return [Array<Hash>] Timeline data structure
      def timeline_data(session_id = nil)
        session_id ||= latest_session_id
        events = @storage.load_session(session_id)

        events.map do |event|
          {
            id: event.id,
            type: event.type,
            timestamp: event.timestamp.iso8601(3),
            source: event.source_to_string,
            data: event.data,
            duration: calculate_duration(event, events)
          }
        end
      end

      private

      # Generate HTML visualization
      # @param events [Array<EventSystem::Event>] The events to visualize
      # @param session_id [String] The session ID
      # @return [String] HTML content
      def generate_html(events, session_id)
        timeline_data = events.map do |event|
          {
            id: event.id,
            type: event.type,
            timestamp: event.timestamp.iso8601(3),
            source: event.source_to_string,
            data: event.data
          }
        end

        <<~HTML
          <!DOCTYPE html>
          <html lang="en">
          <head>
              <meta charset="UTF-8">
              <meta name="viewport" content="width=device-width, initial-scale=1.0">
              <title>Event Timeline - #{session_id}</title>
              <style>
                  body { font-family: Arial, sans-serif; margin: 20px; background-color: #f5f5f5; }
                  .container { max-width: 1200px; margin: 0 auto; background: white; padding: 20px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
                  .header { text-align: center; margin-bottom: 30px; }
                  .stats { display: flex; justify-content: space-around; margin-bottom: 30px; padding: 20px; background: #f8f9fa; border-radius: 5px; }
                  .stat { text-align: center; }
                  .stat-number { font-size: 2em; font-weight: bold; color: #007bff; }
                  .stat-label { color: #666; }
                  .timeline { position: relative; }
                  .timeline-item { margin: 20px 0; padding: 15px; border-left: 4px solid #007bff; background: #f8f9fa; border-radius: 0 5px 5px 0; }
                  .timeline-item:hover { background: #e9ecef; }
                  .event-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 10px; }
                  .event-type { font-weight: bold; color: #007bff; font-size: 1.1em; }
                  .event-time { color: #666; font-size: 0.9em; }
                  .event-source { color: #28a745; font-weight: 500; }
                  .event-data { background: white; padding: 10px; border-radius: 3px; margin-top: 10px; font-family: monospace; font-size: 0.9em; }
                  .event-id { color: #6c757d; font-size: 0.8em; }
                  .filter-controls { margin-bottom: 20px; padding: 15px; background: #e9ecef; border-radius: 5px; }
                  .filter-controls input, .filter-controls select { margin: 0 10px; padding: 5px; }
                  .no-events { text-align: center; color: #666; font-style: italic; padding: 40px; }
              </style>
          </head>
          <body>
              <div class="container">
                  <div class="header">
                      <h1>Event Timeline</h1>
                      <p>Session: #{session_id}</p>
                  </div>
                  
                  <div class="stats">
                      <div class="stat">
                          <div class="stat-number">#{events.length}</div>
                          <div class="stat-label">Total Events</div>
                      </div>
                      <div class="stat">
                          <div class="stat-number">#{events.map(&:type).uniq.length}</div>
                          <div class="stat-label">Event Types</div>
                      </div>
                      <div class="stat">
                          <div class="stat-number">#{events.map(&:source).uniq.length}</div>
                          <div class="stat-label">Sources</div>
                      </div>
                  </div>

                  <div class="filter-controls">
                      <label>Filter by type:</label>
                      <select id="typeFilter">
                          <option value="">All Types</option>
                          #{events.map(&:type).uniq.map { |type| "<option value=\"#{type}\">#{type}</option>" }.join}
                      </select>
                      <label>Search:</label>
                      <input type="text" id="searchFilter" placeholder="Search events...">
                  </div>

                  <div class="timeline" id="timeline">
                      #{events.empty? ? '<div class="no-events">No events found</div>' : events.map { |event| generate_event_html(event) }.join}
                  </div>
              </div>

              <script>
                  const events = #{timeline_data.to_json};
                  
                  function filterEvents() {
                      const typeFilter = document.getElementById('typeFilter').value;
                      const searchFilter = document.getElementById('searchFilter').value.toLowerCase();
                      const timeline = document.getElementById('timeline');
                      
                      const filteredEvents = events.filter(event => {
                          const typeMatch = !typeFilter || event.type === typeFilter;
                          const searchMatch = !searchFilter || 
                              event.type.toLowerCase().includes(searchFilter) ||
                              event.source.toLowerCase().includes(searchFilter) ||
                              JSON.stringify(event.data).toLowerCase().includes(searchFilter);
                          return typeMatch && searchMatch;
                      });
                      
                      timeline.innerHTML = filteredEvents.length === 0 ? 
                          '<div class="no-events">No events match the current filters</div>' :
                          filteredEvents.map(event => generateEventHTML(event)).join('');
                  }
                  
                  function generateEventHTML(event) {
                      return `
                          <div class="timeline-item">
                              <div class="event-header">
                                  <span class="event-type">${event.type}</span>
                                  <span class="event-time">${new Date(event.timestamp).toLocaleString()}</span>
                              </div>
                              <div class="event-source">Source: ${event.source}</div>
                              <div class="event-data">${JSON.stringify(event.data, null, 2)}</div>
                              <div class="event-id">ID: ${event.id}</div>
                          </div>
                      `;
                  }
                  
                  document.getElementById('typeFilter').addEventListener('change', filterEvents);
                  document.getElementById('searchFilter').addEventListener('input', filterEvents);
              </script>
          </body>
          </html>
        HTML
      end

      # Generate HTML for a single event
      # @param event [EventSystem::Event] The event to generate HTML for
      # @return [String] HTML for the event
      def generate_event_html(event)
        <<~HTML
          <div class="timeline-item">
              <div class="event-header">
                  <span class="event-type">#{event.type}</span>
                  <span class="event-time">#{event.timestamp.strftime('%Y-%m-%d %H:%M:%S.%3N')}</span>
              </div>
              <div class="event-source">Source: #{event.source_to_string}</div>
              <div class="event-data">#{JSON.pretty_generate(event.data)}</div>
              <div class="event-id">ID: #{event.id}</div>
          </div>
        HTML
      end

      # Calculate duration between events (for timeline visualization)
      # @param event [EventSystem::Event] The current event
      # @param all_events [Array<EventSystem::Event>] All events for context
      # @return [Float, nil] Duration in seconds, or nil if not applicable
      def calculate_duration(event, all_events)
        # This is a placeholder for more sophisticated duration calculation
        # Could be enhanced to calculate time between related events
        nil
      end
    end
  end
end
