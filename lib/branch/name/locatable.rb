# frozen_string_literal: true

require 'active_support/core_ext/object/blank'
require 'colorize'
require 'pathname'
require 'tmpdir'

module Branch
  module Name
    module Locatable
      module_function

      def home_folder
        Dir.home
      end
      alias global_folder home_folder
      singleton_class.alias_method :global_folder, :home_folder

      def local_folder
        Dir.pwd
      end

      # Is the current folder we're in the same as the global folder?
      def global_folder?
        global_folder == local_folder
      end

      def project_folder(options: {})
        return home_folder if options.blank?

        home_folder
      end

      def temp_folder
        Dir.tmpdir
      end
    end
  end
end
