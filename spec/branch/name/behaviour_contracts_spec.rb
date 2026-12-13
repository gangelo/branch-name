# frozen_string_literal: true

RSpec.describe Branch::Name do
  def project_writer
    settings = { project: true, project_location: dir_pwd, project_files: ['notes.txt'], separator: '-' }
    Object.new.extend(Branch::Name::Projectable).tap do |writer|
      writer.define_singleton_method(:options) { settings }
    end
  end

  it 'replaces inherited file arrays and preserves local false values' do
    configuration = create_configuration
    defaults = { 'create' => { 'project_files' => ['default.txt'], 'downcase' => false } }
    File.write(configuration.global_config_file, { 'create' => { 'project_files' => ['global.txt'], 'downcase' => true } }.to_yaml)
    File.write(configuration.local_config_file, { 'create' => { 'project_files' => ['local.txt'], 'downcase' => false } }.to_yaml)
    expect(configuration.load_options(defaults: defaults)).to eq(
      'create' => { 'project_files' => ['local.txt'], 'downcase' => false }
    )
  end

  it 'creates exactly the requested files rather than extra inherited files' do
    File.write(File.join(dir_home, '.branch-name'), { 'create' => { 'project_files' => ['global.txt'] } }.to_yaml)
    settings = { 'create' => { 'project_files' => ['local.txt'], 'project_location' => dir_pwd, 'interactive' => false } }
    File.write(File.join(dir_pwd, '.branch-name'), settings.to_yaml)
    expect { Branch::Name::CLI.start(['create', '--project', 'Do work', 'TASK1']) }.to output(/Project folder/).to_stdout
    folder = File.join(dir_pwd, 'TASK1_Do_work')
    expect(Dir.children(folder)).to eq(['local.txt'])
    expect(File.read(File.join(folder, 'local.txt'))).to eq('')
  end

  it 'leaves both existing contents and timestamps untouched' do
    folder = File.join(dir_pwd, 'TASK-1')
    FileUtils.mkdir_p(folder)
    file = File.join(folder, 'notes.txt')
    File.write(file, 'existing notes')
    File.utime(Time.utc(2020, 1, 1), Time.utc(2020, 1, 1), file)
    before = [File.read(file), File.stat(file).mtime]
    project_writer.create_project_files!(folder)
    expect([File.read(file), File.stat(file).mtime]).to eq(before)
  end

  it 'does not create the target of an existing dangling symlink' do
    folder = File.join(dir_pwd, 'TASK-1')
    FileUtils.mkdir_p(folder)
    target = File.join(dir_pwd, 'missing-target.txt')
    link = File.join(folder, 'notes.txt')
    File.symlink(target, link)
    project_writer.create_project_files!(folder)
    expect(File.exist?(target)).to be(false)
    expect(File.symlink?(link)).to be(true)
  end

  it 'prefers the actual login over conflicting environment usernames' do
    allow(Etc).to receive(:getlogin).and_return('login_worker')
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('USER').and_return('environment_worker')
    allow(ENV).to receive(:[]).with('USERNAME').and_return('windows_worker')
    options = { separator: '_', format_string: '%u/%t %d' }
    result = Branch::Name::BranchNameService.new(description: 'Name', ticket: 'TASK-123', options: options).call
    expect(result).to eq('login_worker/TASK_123_Name')
  end

  [['macOS', 'pbcopy', true, false], ['Windows', 'clip', false, true]].each do |label, program, mac, windows|
    context "with the #{label} clipboard route" do
      before do
        allow(OS).to receive_messages(mac?: mac, windows?: windows)
        allow(IO).to receive(:popen).and_wrap_original do |original, command, mode, &block|
          expect(command).to eq([program])
          expect(mode).to eq('w')
          process = [Gem.ruby, '-e', 'exit(STDIN.read == "branch\n" ? 0 : 1)']
          original.call(process, mode, &block)
        end
      end

      it 'invokes the correct backend and sends the intended bytes' do
        expect(Branch::Name::Clipable.copy_to_clipboard('branch')).to be(true)
      end
    end
  end

  it 'converts YAML syntax errors into a clear configuration error' do
    configuration = create_configuration
    File.write(configuration.local_config_file, "create: [\n")
    expect { configuration.load_options }.to raise_error(ArgumentError, /Invalid configuration/)
  end

  it 'prints exactly the invalid-format error and exits unsuccessfully' do
    expected = 'ERROR: "branch-name create" was called having argument [-x/--format-string] ' \
      "which did not contain %t and %d format placeholders\n"
    expect do
      expect { Branch::Name::CLI.start(['create', '--format-string', '%d', 'Name']) }
        .to raise_error(SystemExit) { |error| expect(error.status).to eq(1) }
    end.to output(expected).to_stderr
  end

  %i[create_global_config_file! create_local_config_file!].each do |operation|
    it "persists the requested customization through #{operation}" do
      configuration = create_configuration
      configuration.public_send(operation) { |options| options['create']['project_files'] = ['custom.txt'] }
      file = operation == :create_global_config_file! ? configuration.global_config_file : configuration.local_config_file
      expect(YAML.safe_load_file(file)['create']['project_files']).to eq(['custom.txt'])
    end
  end
end
