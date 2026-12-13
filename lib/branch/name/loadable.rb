# frozen_string_literal: true

require 'active_support/core_ext/hash/deep_merge'
require 'erb'
require 'yaml'
require_relative 'configurable'

module Branch
  module Name
    module Loadable
      include Configurable

      CREATE_OPTION_RULES = [
        [%w[debug downcase interactive project verbose], 'true or false', ->(value) { value in true | false }],
        [%w[separator project_location], 'a string', ->(value) { value.is_a?(String) }],
        [%w[format_string], 'a string or null', ->(value) { value in String | nil }],
        [%w[project_files], 'a list of strings or null',
         ->(value) { value.nil? || (value.is_a?(Array) && value.all?(String)) }]
      ].freeze
      private_constant :CREATE_OPTION_RULES

      def load_options(defaults: {})
        defaults.deep_dup
          .deep_merge(load_config(global_config_file))
          .deep_merge(load_config(local_config_file))
      end

      def load_config(config_file)
        return {} unless File.exist? config_file

        config = YAML.safe_load(ERB.new(File.read(config_file)).result)
        return {} if config.nil?

        validate_config(config, config_file)
        config
      rescue Psych::Exception => e
        raise ArgumentError, "Invalid configuration #{config_file}: #{e.message}"
      end

      private

      def validate_config(config, config_file)
        unless config.is_a?(Hash) && config.values.all?(Hash)
          raise ArgumentError, "Configuration #{config_file} must contain a mapping of command option mappings"
        end

        validate_create_options(config.fetch('create', {}), config_file)
      end

      def validate_create_options(options, config_file)
        CREATE_OPTION_RULES.each do |names, type, valid|
          names.each do |option|
            next unless options.key?(option) && !valid.call(options.fetch(option))

            raise ArgumentError, "Invalid configuration #{config_file}: create.#{option} must be #{type}"
          end
        end
      end
    end
  end
end
