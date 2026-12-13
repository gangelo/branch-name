# frozen_string_literal: true

RSpec.shared_context 'with config files' do
  before do
    FileUtils.mkdir_p([dir_home, dir_pwd, dir_tmp])
    allow(Dir).to receive_messages(home: dir_home, pwd: dir_pwd, tmpdir: dir_tmp)
    # Keep feature tests away from the user's real system clipboard.
    allow(OS).to receive_messages(mac?: false, windows?: false)
  end

  after do
    FileUtils.remove_entry_secure(temporary_root)
  end

  let(:temporary_root) { Dir.mktmpdir('branch-name-spec-', ENV.fetch('BRANCH_NAME_TEST_TMPDIR', Dir.tmpdir)) }
  let(:dir_home) { File.join(temporary_root, 'home') }
  let(:dir_pwd) { File.join(temporary_root, 'pwd') }
  let(:dir_tmp) { File.join(temporary_root, 'tmp') }
end

RSpec.configure do |config|
  config.include_context 'with config files'
end
