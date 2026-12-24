# frozen_string_literal: true

ENV['RAILS_ENV'] = 'test'

require 'rails'
require 'active_record/railtie'
require 'action_controller/railtie'
require 'blazer'
require 'blazer/plus'

module Dummy
  class Application < Rails::Application
    config.root = File.expand_path('..', __dir__)
    config.load_defaults Rails::VERSION::STRING.to_f
    config.eager_load = false
    config.logger = Logger.new(nil)
    config.secret_key_base = 'dummy'
    # Raise errors instead of rendering them, so that they are not mistaken for a rejection.
    config.action_dispatch.show_exceptions = :none
    config.action_controller.allow_forgery_protection = false
  end
end

Dummy::Application.initialize!

ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table :blazer_queries, force: true do |t|
    t.references :creator
    t.string :name
    t.text :description
    t.text :statement
    t.string :data_source
    t.string :status
    t.timestamps null: false
  end

  create_table :blazer_checks, force: true do |t|
    t.references :query
    t.string :state
    t.timestamps null: false
  end
end
