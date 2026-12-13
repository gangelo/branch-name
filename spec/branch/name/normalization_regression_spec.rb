# frozen_string_literal: true

RSpec.describe Branch::Name::BranchNameService do
  let(:options) { { separator: '_', format_string: '%t %d' } }

  def generate(description: 'Fix naming', ticket: 'TASK-123', **overrides)
    described_class.new(description: description, ticket: ticket, options: options.merge(overrides)).call
  end

  it 'does not need a login name without the username placeholder' do
    expect(Etc).not_to receive(:getlogin)
    expect(generate).to eq('TASK_123_Fix_naming')
  end

  it 'uses the environment username when there is no login session' do
    allow(Etc).to receive(:getlogin).and_return(nil)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('USER').and_return('worker')
    expect(generate(format_string: '%u/%t %d')).to eq('worker/TASK_123_Fix_naming')
  end

  it 'treats replacement backslashes as literal description text' do
    expect(generate(description: 'Fix \\& substitution')).to eq('TASK_123_Fix_substitution')
  end

  it 'treats replacement backslashes as literal ticket text' do
    expect(generate(ticket: 'TASK\\&123')).to eq('TASK_123_Fix_naming')
  end

  it 'preserves repeated letters when the separator is a letter' do
    expect(generate(description: 'extra boxx', ticket: 'TASK', separator: 'x')).to eq('TASKxextraxboxx')
  end

  it 'preserves a separator made of multiple characters' do
    expect(generate(separator: '--')).to eq('TASK--123--Fix--naming')
  end
  it 'falls back to the Windows username when USER is unavailable' do
    allow(Etc).to receive(:getlogin).and_return(nil)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('USER').and_return(nil)
    allow(ENV).to receive(:[]).with('USERNAME').and_return('windows_worker')
    expect(generate(format_string: '%u/%t %d')).to eq('windows_worker/TASK_123_Fix_naming')
  end

  it 'reports a missing username only when the placeholder is requested' do
    allow(Etc).to receive(:getlogin).and_return(nil)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('USER').and_return(nil)
    allow(ENV).to receive(:[]).with('USERNAME').and_return(nil)
    expect { generate(format_string: '%u/%t %d') }.to raise_error(ArgumentError, /username could not be determined/)
  end

end
