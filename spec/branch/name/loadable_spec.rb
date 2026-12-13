# frozen_string_literal: true

RSpec.describe Branch::Name::Loadable do
  subject(:configuration) { create_configuration }

  let(:defaults) { { 'create' => { 'separator' => '_', 'downcase' => false, 'project_files' => ['notes.txt'] } } }

  it 'merges defaults, global settings, and local settings per option' do
    File.write(configuration.global_config_file, { 'create' => { 'downcase' => true, 'separator' => '-' } }.to_yaml)
    File.write(configuration.local_config_file, { 'create' => { 'separator' => '/' } }.to_yaml)
    expect(configuration.load_options(defaults: defaults)).to eq(
      'create' => { 'separator' => '/', 'downcase' => true, 'project_files' => ['notes.txt'] }
    )
  end

  it 'returns independent nested defaults when no files exist' do
    loaded = configuration.load_options(defaults: defaults)
    loaded['create']['project_files'] << 'custom.txt'
    expect(defaults['create']['project_files']).to eq(['notes.txt'])
  end

  it 'treats an empty configuration file as no overrides' do
    File.write(configuration.local_config_file, '')
    expect(configuration.load_options(defaults: defaults)).to eq(defaults)
  end

  [[], false, 'invalid', { 'create' => [] }].each do |content|
    it "rejects configuration with an invalid mapping shape: #{content.inspect}" do
      File.write(configuration.local_config_file, content.to_yaml)
      expect { configuration.load_options(defaults: defaults) }.to raise_error(ArgumentError, /mapping/)
    end
  end

  it 'preserves configuration template evaluation' do
    File.write(configuration.local_config_file, "create:\n  separator: \"<%= '-' %>\"\n")
    expect(configuration.load_options(defaults: defaults)['create']['separator']).to eq('-')
  end

  {
    'separator' => [false, 'a string'],
    'format_string' => [42, 'a string or null'],
    'project_location' => [23, 'a string'],
    'downcase' => ['false', 'true or false'],
    'interactive' => [0, 'true or false'],
    'debug' => [1, 'true or false'],
    'verbose' => ['true', 'true or false'],
    'project_files' => [['notes.txt', 42], 'a list of strings or null']
  }.each do |option, (value, expected_type)|
    it "reports the source, option and expected type for invalid #{option}" do
      path = configuration.global_config_file
      File.write(path, { 'create' => { option => value } }.to_yaml)

      expect { configuration.load_options(defaults: defaults) }.to raise_error(
        ArgumentError, "Invalid configuration #{path}: create.#{option} must be #{expected_type}"
      )
    end
  end

  it 'preserves explicit null for a default format and no project files' do
    options = { 'format_string' => nil, 'project_files' => nil }
    File.write(configuration.local_config_file, { 'create' => options }.to_yaml)
    expect(configuration.load_options(defaults: defaults)['create']).to eq(defaults['create'].merge(options))
  end
end
