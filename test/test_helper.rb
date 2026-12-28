require "simplecov"
SimpleCov.start "rails" do
  minimum_coverage 80
end

ENV["RAILS_ENV"] = "test"
require File.expand_path('../../config/environment', __FILE__)
require 'rails/test_help'

class ActiveSupport::TestCase
  # Each test creates its own records, and starts with empty caches.
  setup do
    Rails.cache.clear
    FileUtils.rm_rf(ActionController::Base.page_cache_directory)
  end
end
