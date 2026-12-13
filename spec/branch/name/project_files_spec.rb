# frozen_string_literal: true

RSpec.describe Branch::Name::Projectable do
  subject(:projectable) do
    Class.new do
      include Branch::Name::Projectable
      attr_reader :options

      def initialize(options)
        @options = options
      end
    end.new(project: true, project_location: dir_pwd, project_files: filenames, separator: '-')
  end

  let(:filenames) { ['notes.txt'] }
  let(:project_folder) { File.join(dir_pwd, 'TASK-123') }

  it 'creates a valid project and preserves existing file contents' do
    projectable.create_project!('TASK-123')
    File.write(File.join(project_folder, 'notes.txt'), 'existing notes')
    projectable.create_project!('TASK-123')
    expect(File.read(File.join(project_folder, 'notes.txt'))).to eq('existing notes')
  end

  ['../escape.txt', '..\\escape.txt', '/absolute.txt', 'C:escape.txt', '.', '..', '', nil].each do |filename|
    context "with unsafe project file #{filename.inspect}" do
      let(:filenames) { ['safe.txt', filename] }

      it 'rejects the file list before creating a project or any files' do
        expect { projectable.create_project!('TASK-123') }.to raise_error(ArgumentError, /project file/)
        expect(Dir.exist?(project_folder)).to be(false)
        expect(File.exist?(File.join(dir_pwd, 'escape.txt'))).to be(false)
      end
    end
  end
  context 'when the project filename normalizes to nothing' do
    it 'does not create files directly in the parent directory' do
      expect { projectable.create_project!('///') }.to raise_error(ArgumentError, /project folder/)
      expect(File.exist?(File.join(dir_pwd, 'notes.txt'))).to be(false)
    end
  end

  context 'when the project file list is false' do
    let(:filenames) { false }

    it 'rejects a non-array file list before making a project' do
      expect { projectable.create_project!('TASK-123') }.to raise_error(ArgumentError, /project files/)
      expect(Dir.exist?(project_folder)).to be(false)
    end
  end

  it 'preserves the public project-file creation hook' do
    projectable.define_singleton_method(:create_project_files!) { |folder| File.write(File.join(folder, 'custom.txt'), 'hook') }
    projectable.create_project!('TASK-123')
    expect(File.read(File.join(project_folder, 'custom.txt'))).to eq('hook')
  end

  context 'when no project files are requested' do
    let(:filenames) { nil }

    it 'keeps the existing nil return from the public file helper' do
      FileUtils.mkdir_p(project_folder)
      expect(projectable.create_project_files!(project_folder)).to be_nil
      expect(Dir.children(project_folder)).to eq([])
    end
  end

end
