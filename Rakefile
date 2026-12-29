# frozen_string_literal: true

require 'bundler/setup'
require 'shellwords'

APP_RAKEFILE = File.expand_path('test/dummy/Rakefile', __dir__)
load 'rails/tasks/engine.rake'

require 'bundler/gem_tasks'

desc 'Run the engine tests with padded_cell (arguments in TESTOPTS)'
task :test do
  # The dummy app shares a database and SQLite cleans by deletion.
  sh 'bundle', 'exec', 'padded_cell', '-j', '1', *Shellwords.split(ENV.fetch('TESTOPTS', ''))
end

task default: :test
