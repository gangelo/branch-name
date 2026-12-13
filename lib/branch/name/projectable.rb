# frozen_string_literal: true

require 'fileutils'
require_relative 'locatable'
require_relative 'normalizable'

module Branch
  module Name
    module Projectable
      include Locatable
      include Normalizable

      def create_project!(branch_name)
        raise 'options[:project] is false' unless options[:project]

        project_files = validated_project_files
        project_folder = project_folder_for branch_name
        if Dir.exist?(project_folder)
          puts "Project folder \"#{project_folder}\" already exists"
          create_project_files!(project_folder)
          return
        end

        FileUtils.mkdir_p(project_folder)
        create_project_files!(project_folder)
        print_created_project(project_folder, project_files)
      end

      def create_project_files!(project_folder)
        raise 'options[:project] is false' unless options[:project]
        raise "Project folder \"#{project_folder}\" does not exist" unless Dir.exist? project_folder

        project_files = validated_project_files
        return if project_files.empty?

        write_project_files(project_folder, project_files)
      end

      def project_folder_for(branch_name)
        branch_name = project_folder_name_from branch_name
        raise ArgumentError, 'project folder name is empty after normalization' if branch_name.blank?

        project_location = Time.now.strftime(options[:project_location])
        File.join(project_location, branch_name)
      end

      private

      def validated_project_files
        files = options[:project_files]
        return [] if files.nil?

        raise ArgumentError, 'project files must be an Array' unless files.is_a?(Array)

        files.each do |filename|
          valid = filename.is_a?(String) && filename.present? &&
                  !filename.match?(%r{[\x00\\/:]}) && !filename.match?(/\A[. ]+\z/)
          raise ArgumentError, "Invalid project file: #{filename.inspect}; use a plain filename" unless valid
        end
      end

      def write_project_files(project_folder, project_files)
        project_files.each do |project_file|
          full_file_name = File.join(project_folder, project_file)
          next if File.exist?(full_file_name) || File.symlink?(full_file_name)

          FileUtils.touch(full_file_name)
          puts "Created project file \"#{full_file_name}\"" if options[:verbose]
        end
      end

      def print_created_project(project_folder, project_files)
        if project_files.empty?
          puts "Project folder \"#{project_folder}\" was created.".green
        else
          puts "Project folder \"#{project_folder}\" was created with project files:".green
          project_files.each { |project_file| puts "- #{project_file}".green }
        end
      end
    end
  end
end
