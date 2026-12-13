# frozen_string_literal: true

require 'active_support/core_ext/object/blank'

if ENV['BRANCH_NAME_ENV'] == 'development'
  require 'dotenv'
  Dotenv.load(File.expand_path('../../.env.development', __dir__))
  require 'pry-byebug'
end

Dir.glob("#{__dir__}/name/**/*.rb").each do |file|
  require file
end
