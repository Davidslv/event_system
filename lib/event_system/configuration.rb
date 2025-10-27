# frozen_string_literal: true

module EventSystem
  # Configuration class for the EventSystem
  # Provides a centralized way to configure storage, logging, and other options
  class Configuration
    attr_accessor :storage_type, :storage_options, :logger, :session_id, :auto_flush

    # Initialize a new configuration
    def initialize
      @storage_type = :memory
      @storage_options = {}
      @logger = nil
      @session_id = nil
      @auto_flush = true
    end

    # Get the storage class based on the configured type
    # @return [Class] The storage class to use
    def storage_class
      case @storage_type
      when :memory
        Storage::MemoryStore
      when :file
        Storage::FileStore
      else
        raise ArgumentError, "Unknown storage type: #{@storage_type}. Available types: :memory, :file"
      end
    end

    # Create a new storage instance with the current configuration
    # @return [EventSystem::Storage::Base] A new storage instance
    def create_storage
      storage_class.new(*storage_constructor_args)
    end

    # Get the logger instance, creating a default one if none is set
    # @return [Logger] The logger instance
    def logger
      @logger ||= create_default_logger
    end

    # Set the logger
    # @param logger [Logger] The logger to use
    def logger=(logger)
      @logger = logger
    end

    # Get the current session ID, creating one if none is set
    # @return [String] The current session ID
    def session_id
      @session_id ||= Time.now.strftime("%Y%m%d_%H%M%S")
    end

    # Set the session ID
    # @param session_id [String] The session ID to use
    def session_id=(session_id)
      @session_id = session_id
    end

    # Reset the configuration to defaults
    # @return [void]
    def reset!
      @storage_type = :memory
      @storage_options = {}
      @logger = nil
      @session_id = nil
      @auto_flush = true
    end

    # Validate the current configuration
    # @return [Boolean] True if configuration is valid
    def valid?
      return false unless [:memory, :file].include?(@storage_type)
      return false if @storage_options.nil?

      case @storage_type
      when :file
        directory = @storage_options[:directory] || @storage_options['directory']
        return false if directory.nil? || directory.empty?
      end

      true
    end

    # Get configuration as a hash
    # @return [Hash] Configuration as a hash
    def to_h
      {
        storage_type: @storage_type,
        storage_options: @storage_options,
        session_id: @session_id,
        auto_flush: @auto_flush
      }
    end

    private

    # Get arguments for storage constructor
    # @return [Array] Arguments for the storage constructor
    def storage_constructor_args
      case @storage_type
      when :memory
        [@session_id]
      when :file
        directory = @storage_options[:directory] || @storage_options['directory'] || "event_logs"
        [directory, @session_id]
      else
        []
      end
    end

    # Create a default logger
    # @return [Logger] A default logger instance
    def create_default_logger
      require 'logger'
      logger = Logger.new($stdout)
      logger.level = Logger::INFO
      logger.formatter = proc do |severity, datetime, progname, msg|
        "[#{datetime.strftime('%Y-%m-%d %H:%M:%S')}] #{severity}: #{msg}\n"
      end
      logger
    end
  end
end
