# frozen_string_literal: true

RSpec.describe Branch::Name::Configurable do
  subject(:configuration) { create_configuration }

  around do |example|
    defaults = described_class::DEFAULT_BRANCH_NAME_OPTIONS
    snapshot = Marshal.load(Marshal.dump(defaults))
    example.run
  ensure
    defaults['create'].replace(snapshot['create'])
  end

  %i[create_global_config_file! create_local_config_file!].each do |operation|
    it "keeps nested defaults unchanged after #{operation}" do
      expected = Marshal.load(Marshal.dump(described_class::DEFAULT_BRANCH_NAME_OPTIONS))
      configuration.public_send(operation) { |options| options['create']['project_files'] << 'custom.txt' }
      expect(described_class::DEFAULT_BRANCH_NAME_OPTIONS).to eq(expected)
    end
  end
end
