# frozen_string_literal: true

require 'open3'

RSpec.describe 'Building the gem' do
  it 'fails rather than creating an empty archive from outside the checkout' do
    gemspec = File.expand_path('../../../branch-name.gemspec', __dir__)
    archive = File.join(dir_tmp, 'branch-name.gem')
    command = 'require "rubygems/gem_runner"; Gem::GemRunner.new.run(ARGV)'
    output, status = Open3.capture2e(
      { 'RUBYOPT' => nil }, Gem.ruby, '-e', command, '--', 'build', '--norc',
      gemspec, '--output', archive, chdir: dir_tmp
    )

    expect(status.success?).to be(false)
    expect(File.exist?(archive)).to be(false)
    expect(output).to include('are not files')
  end
end
