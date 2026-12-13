# frozen_string_literal: true

require 'open3'

RSpec.describe Branch::Name do
  it 'prints an already formatted branch name unchanged' do
    expect { Branch::Name::CLI.start(['create', 'feat/my-branch']) }
      .to output("Branch name: \"feat/my-branch\"\n").to_stdout
  end

  it 'honors downcase for an already formatted branch name' do
    expect { Branch::Name::CLI.start(['create', '--downcase', 'Feat/My-Branch']) }
      .to output("Branch name: \"feat/my-branch\"\n").to_stdout
  end

  [
    [%w[--separator=__ feat/my-branch], 'feat/my__branch'],
    [['--format-string', '%t %d/fix', 'feat/my-branch'], 'feat/my_branch/fix'],
    [%w[feat/my-branch TASK-123], 'TASK_123_feat/my_branch']
  ].each do |arguments, name|
    it "formats the branch name when called with #{arguments.join(' ')}" do
      expect { Branch::Name::CLI.start(['create', *arguments]) }.to output("Branch name: \"#{name}\"\n").to_stdout
    end
  end

  it 'preserves valid slash-separated names when input contains repeated slashes' do
    options = { separator: '/', format_string: '%t %d' }
    name = Branch::Name::BranchNameService.new(description: 'feature//name', ticket: 'TASK123', options: options).call
    expect(name).to eq('TASK123/feature/name')
    _, _, status = Open3.capture3('git', 'check-ref-format', '--branch', name)
    expect(status.success?).to be(true)
  end

  it 'prints a valid Git branch name for repeated slashes with the default separator' do
    name = 'test_/me'
    expect { Branch::Name::CLI.start(['create', ' test //me ']) }
      .to output("Branch name: \"#{name}\"\n").to_stdout

    _, error, status = Open3.capture3('git', 'check-ref-format', '--branch', name)
    expect(status.success?).to be(true), error
  end

  it 'rejects a NUL filename before creating any project files or folders' do
    settings = { project: true, project_location: dir_pwd, project_files: ['first.txt', "bad\0.txt"], separator: '-' }
    writer = Object.new.extend(Branch::Name::Projectable)
    writer.define_singleton_method(:options) { settings }
    expect { writer.create_project!('TASK-1') }.to raise_error(ArgumentError)
    folder = File.join(dir_pwd, 'TASK-1')
    expect([Dir.exist?(folder), File.exist?(File.join(folder, 'first.txt'))]).to eq([false, false])
  end

  it 'loads the temporary-folder dependency in a fresh application process' do
    library = File.expand_path('../../../lib', __dir__)
    _, stderr, status = Open3.capture3({ 'RUBYOPT' => nil }, Gem.ruby, '-I', library,
      '-rbranch/name', '-e', 'abort "not a directory" unless File.directory?(Branch::Name::Locatable.temp_folder)')
    expect(status.success?).to be(true), stderr
  end
end
