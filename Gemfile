# frozen_string_literal: true

source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem 'rails', '~> 8.0.4', '>= 8.0.4.1'

# Use postgresql as the database for Active Record
gem 'pg', '~> 1.1'

# Use the Puma web server [https://github.com/puma/puma]
gem 'puma', '< 8'

# Build JSON APIs with ease [https://github.com/rails/jbuilder]
# gem "jbuilder"

# Use Redis adapter to run Action Cable in production
# gem "redis", "~> 4.0"

# Use Kredis to get higher-level data types in Redis [https://github.com/rails/kredis]
# gem "kredis"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# gem "image_processing", "~> 1.2"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: %i[windows jruby]

# Reduces boot times through caching; required in config/boot.rb
gem 'base64'
gem 'bootsnap', require: false
gem 'drb', require: false
gem 'mutex_m', require: false

gem 'activerecord-session_store'
gem 'hamlit'
gem 'hamlit-rails'

gem 'simple_form'

gem 'draper'

gem 'shakapacker', '9.5.0'

gem 'cancancan'
gem 'devise'

gem 'chartkick'

# Use of MUSE Login (REQ-01)
# The system must authenticate all users via university SSO (MUSE credentials)
# using the epiCAS gem. epiCas is a private gem so the uni VPN is required to
# install.
gem 'epi_cas', git: 'git@git.shefcompsci.org.uk:gems/epi_cas.git'

# CSV handling
gem 'activerecord-import'
# smarter_csv 1.16.x ships a native C extension that SIGILLs on Ruby 3.4
# (calls rb_new_parse_context against the old parser ABI; we're on Prism).
# Pinning to the 1.15 line which is pure Ruby and works on 3.4.
gem 'smarter_csv', '~> 1.15.0'

# Excel Export
gem 'caxlsx'
gem 'caxlsx_rails'

# Excel Import
gem 'roo', '~> 3.0.0'

gem 'daemons'
gem 'delayed_job'
gem 'delayed_job_active_record'
gem 'whenever'

gem 'sanitize_email'

gem 'sentry-rails'
gem 'sentry-ruby'

gem 'bootstrap-icons-helper'
gem 'pagy'
gem 'ransack'
gem 'turbo-rails'
gem 'prawn'
gem 'prawn-table'
gem 'stimulus-rails'
gem 'matrix' # prawn needds matrix; removed from Ruby default gems in 3.1+

group :development, :test do
  gem 'factory_bot_rails'
  # For the sake of keeping code clean and consistent, we have RuboCop
  # The extensions are recommended by RuboCop,
  gem 'rubocop', require: false
  gem 'rubocop-capybara', require: false
  gem 'rubocop-factory_bot', require: false
  gem 'rubocop-haml', require: false
  gem 'rubocop-migration', require: false
  gem 'rubocop-rails', require: false
  gem 'rubocop-rspec', require: false
  gem 'rubocop-rspec_rails', require: false
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem 'web-console'

  gem 'debug', platforms: %i[mri windows], require: 'debug/prelude'

  gem 'annotaterb'
  gem 'brakeman'
  gem 'bundler-audit'
  gem 'letter_opener'

  gem 'capistrano'
  gem 'capistrano-bundler', require: false
  gem 'capistrano-passenger', require: false
  gem 'capistrano-rails', require: false
  gem 'capistrano-rvm', require: false
  gem 'capistrano-yarn', require: false

  gem 'bcrypt_pbkdf', '>= 1.0', '< 2.0'
  gem 'ed25519', '>= 1.2', '< 2.0'

  gem 'epi_deploy', git: 'https://github.com/epigenesys/epi_deploy.git'
end

group :test do
  gem 'axe-core-rspec'
  gem 'capybara'
  gem 'capybara-lockstep'
  gem 'database_cleaner'
  gem 'launchy'
  gem 'rspec-rails'
  gem 'selenium-webdriver'
  gem 'simplecov'
end
