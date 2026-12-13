# frozen_string_literal: true

require 'open3'

RSpec.describe Branch::Name::Normalizable do
  it 'loads Etc in a fresh process without development dependencies' do
    library = File.expand_path('../../../lib', __dir__)
    _, stderr, status = Open3.capture3({ 'RUBYOPT' => nil }, Gem.ruby, '-I', library,
      '-rbranch/name/normalizable', '-e', 'abort "Etc was not loaded" unless defined?(Etc)')
    expect(status.success?).to be(true), stderr
  end
end
