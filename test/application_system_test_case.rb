# frozen_string_literal: true

require "test_helper"
require "capybara/cuprite"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :cuprite, screen_size: [ 1200, 900 ], options: { headless: true, process_timeout: 30 }

  # Covers a cold Chrome boot on CI runners.
  def maxitest_timeout = 60
end
