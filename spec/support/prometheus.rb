# frozen_string_literal: true

require "net/http"
require "uri"
require "json"

# Thin client for the Prometheus running in docker-compose. Used to prove
# Prometheus actually scraped the app's /metrics endpoint (not just that
# the endpoint exists).
module Prometheus
  BASE = ENV.fetch("PROMETHEUS_URL", "http://127.0.0.1:9090")

  module_function

  # Instant query. Returns the parsed result vector (possibly empty).
  def query(promql)
    uri = URI("#{BASE}/api/v1/query")
    uri.query = URI.encode_www_form(query: promql)
    res = Net::HTTP.get_response(uri)
    return [] unless res.code == "200"

    JSON.parse(res.body).dig("data", "result") || []
  end

  # Poll a query until it returns a non-empty result (Prometheus needs a
  # scrape cycle or two to pick the app's metrics up).
  def wait_for_series(promql, timeout: 30)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    loop do
      result = query(promql)
      return result if result.any?
      break if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 1
    end
    []
  end

  # Is the app target being scraped and healthy?
  def app_target_up?
    query('up{job="rails-app"}').any? { |r| r["value"] && r["value"][1] == "1" }
  end
end
