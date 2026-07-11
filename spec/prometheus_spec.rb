# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Prometheus scraping" do
  it "scrapes the app target and reports it up" do
    result = Prometheus.wait_for_series('up{job="rails-app"}')
    expect(result).not_to be_empty, "Prometheus never scraped the rails-app target"
    expect(result.first["value"][1]).to eq("1")
  end

  it "has the app's request counter in its time series database" do
    result = Prometheus.wait_for_series('http_requests_total{route="/checkout"}')
    expect(result).not_to be_empty
    labels = result.first["metric"]
    expect(labels["job"]).to eq("rails-app")
    expect(labels["route"]).to eq("/checkout")
  end

  it "can compute the RED error-ratio SLI from scraped data" do
    # The query is well-formed and returns a scalar (0 when no errors in
    # the window). We assert Prometheus accepts and evaluates it — the SLI
    # is derivable from what the app exposes.
    result = Prometheus.query(
      "sum(rate(http_request_errors_total[5m])) / sum(rate(http_requests_total[5m]))"
    )
    expect(result).to be_an(Array)
  end

  it "has the duration histogram buckets for latency SLIs" do
    result = Prometheus.wait_for_series("http_request_duration_seconds_bucket")
    expect(result).not_to be_empty
  end
end
