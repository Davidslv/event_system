# frozen_string_literal: true

require_relative "lib/event_system/version"

Gem::Specification.new do |spec|
  spec.name = "event_system"
  spec.version = EventSystem::VERSION
  spec.authors = ["David Silva"]
  spec.email = ["davidslv@users.noreply.github.com"]

  spec.summary = "A flexible, agnostic event system for Ruby applications"
  spec.description = "Event-driven architecture with pluggable storage backends, visualization tools, and comprehensive logging. Perfect for building decoupled, maintainable applications."
  spec.homepage = "https://github.com/davidslv/event_system"
  spec.required_ruby_version = ">= 2.7.0"
  spec.license = "MIT"

  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/davidslv/event_system"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Core dependencies
  spec.add_dependency "json", "~> 2.0"

  # Development dependencies
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rubocop", "~> 1.0"
  spec.add_development_dependency "yard", "~> 0.9"
  spec.add_development_dependency "simplecov", "~> 0.21"

  # Optional dependencies for extended functionality
  spec.add_development_dependency "redis", "~> 4.0"
  spec.add_development_dependency "pg", "~> 1.0"
end
