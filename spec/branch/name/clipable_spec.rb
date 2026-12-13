# frozen_string_literal: true

RSpec.describe Branch::Name::Clipable, type: :module do
  before do
    allow(OS).to receive_messages(mac?: false, windows?: false)
  end

  describe '.copy_to_clipboard' do
    context 'when macOS' do
      before do
        allow(OS).to receive(:mac?).and_return true
        allow(described_class).to receive(:copy_to_clipboard_macos).and_return true
      end

      after do
        described_class.copy_to_clipboard('text')
      end

      it 'calls copy_to_clipboard_macos' do
        expect(described_class).to receive(:copy_to_clipboard_macos).once
      end
    end

    context 'when windows' do
      before do
        allow(OS).to receive(:windows?).and_return true
        allow(described_class).to receive(:copy_to_clipboard_windows).and_return true
      end

      after do
        described_class.copy_to_clipboard('text')
      end

      it 'calls copy_to_clipboard_windows' do
        expect(described_class).to receive(:copy_to_clipboard_windows).once
      end
    end
  end
  describe '.copy_to_clipboard_with' do
    it 'reports success only when the subprocess reads the intended text' do
      command = [Gem.ruby, '-e', 'exit(STDIN.read == "branch\\n" ? 0 : 1)']
      expect(described_class.copy_to_clipboard_with(app: command, text: 'branch')).to be(true)
    end

    it 'reports a failed clipboard subprocess' do
      command = [Gem.ruby, '-e', 'STDIN.read; exit 1']
      expect(described_class.copy_to_clipboard_with(app: command, text: 'branch')).to be(false)
    end

    it 'handles an unavailable clipboard executable' do
      missing = File.join(temporary_root, 'missing-clipboard')
      expect(described_class.copy_to_clipboard_with(app: missing, text: 'branch')).to be(false)
    end
  end

  it 'does not report success when the platform clipboard helper fails' do
    allow(OS).to receive(:mac?).and_return(true)
    allow(described_class).to receive(:copy_to_clipboard_macos).and_return(false)
    expect(described_class.copy_to_clipboard('branch')).to be(false)
  end

end
