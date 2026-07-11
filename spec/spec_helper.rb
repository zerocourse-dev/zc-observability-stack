# frozen_string_literal: true

require_relative "support/app_server"
require_relative "support/spans"
require_relative "support/prometheus"

ROOT = File.expand_path("..", __dir__)

# Drives the app once for the whole suite: a batch of successful checkouts
# and a couple of failures, so the trace, metric, and log specs all read
# from the same run. Boots the app server, waits for Prometheus to scrape.
module Traffic
  module_function

  def generate!
    return if @generated

    # Start from a clean collector so the trace specs only see spans from
    # THIS run. A restart keeps old logs, so force-recreate the container
    # (fresh, empty log stream — the debug exporter's log is the span
    # source read by spec/support/spans.rb).
    system("cd #{ROOT} && docker compose up -d --force-recreate otel-collector >/dev/null 2>&1")
    sleep 4
    AppServer.start!
    8.times { |i| AppServer.post("/checkout", "order_id" => "spec-#{i}") }
    2.times { AppServer.post("/checkout/fail") }
    # Give the collector's batch processor and Prometheus's scrape loop a
    # moment to catch up.
    Spans.wait_for("HTTP POST /checkout")
    Prometheus.wait_for_series('http_requests_total{route="/checkout"}')
    @generated = true
  end
end

RSpec.configure do |config|
  config.expect_with :rspec do |e|
    e.include_chain_clauses_in_custom_matcher_descriptions = true
  end
  config.order = :defined

  config.before(:suite) { Traffic.generate! }
  config.after(:suite) { AppServer.stop! }
end
