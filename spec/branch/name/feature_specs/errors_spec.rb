# frozen_string_literal: true

RSpec.describe Branch::Name::CLI do
  it 'reports invalid descriptions on stderr with a failing exit status' do
    expect do
      expect { described_class.start(['create', '']) }.to raise_error(SystemExit) { |error| expect(error.status).to eq(1) }
    end.to output(/description is required/).to_stderr
  end

  it 'uses Thor native error output without requiring a message argument' do
    expect { described_class.new.say_error }.to output("\n").to_stderr
  end

  it 'keeps command-line options ahead of partial local configuration' do
    File.write(File.join(dir_pwd, '.branch-name'), "create:\n  separator: '-'\n")
    expect { described_class.start(['create', '--separator', '_', 'Fix naming', 'TASK-123']) }
      .to output(/TASK_123_Fix_naming/).to_stdout
  end
  it 'reports invalid format placeholders without a backtrace' do
    expect do
      expect { described_class.start(['create', '--format-string', '%d', 'Fix naming']) }.to raise_error(SystemExit)
    end.to output(/did not contain %t and %d/).to_stderr
  end

  it 'creates a project using partial local defaults' do
    settings = { 'create' => { 'interactive' => false, 'project_location' => dir_pwd, 'project_files' => ['notes.txt'] } }
    File.write(File.join(dir_pwd, '.branch-name'), settings.to_yaml)
    expect { described_class.start(['create', '--project', 'Fix naming', 'TASK-123']) }.to output(/Project folder/).to_stdout
    expect(File.read(File.join(dir_pwd, 'TASK_123_Fix_naming', 'notes.txt'))).to eq('')
  end

  it 'honors a configured boolean when no command-line override is supplied' do
    File.write(File.join(dir_pwd, '.branch-name'), "create:\n  downcase: true\n")
    expect { described_class.start(['create', 'Fix naming', 'TASK-123']) }.to output(/task_123_fix_naming/).to_stdout
  end

  it 'honors an explicit false command-line override' do
    File.write(File.join(dir_pwd, '.branch-name'), "create:\n  downcase: true\n")
    expect { described_class.start(['create', '--no-downcase', 'Fix naming', 'TASK-123']) }
      .to output(/TASK_123_Fix_naming/).to_stdout
  end

  it 'rejects a quoted project boolean before creating a project' do
    settings = { 'project' => 'false', 'interactive' => false, 'project_location' => dir_tmp }
    path = File.join(dir_pwd, '.branch-name')
    File.write(path, { 'create' => settings }.to_yaml)

    expect do
      expect { described_class.start(['create', 'Fix naming', 'TASK-123']) }
        .to raise_error(SystemExit) { |error| expect(error.status).to eq(1) }
    end.to output("Invalid configuration #{path}: create.project must be true or false\n").to_stderr

    expect(Dir.children(dir_tmp)).to be_empty
  end

end
