# frozen_string_literal: true

require "spec_helper"

RSpec.describe "RED and USE metrics" do
  let(:body) { AppServer.get("/metrics").body }

  it "serves the /metrics endpoint in Prometheus exposition format" do
    res = AppServer.get("/metrics")
    expect(res.code).to eq("200")
    expect(res["content-type"]).to include("text/plain")
    expect(body).to include("# TYPE")
  end

  # RED: Rate.
  it "exposes a request counter labelled by route and status (Rate)" do
    expect(body).to match(/http_requests_total\{[^}]*route="\/checkout"[^}]*status="200"[^}]*\}\s+\d/)
  end

  # RED: Errors.
  it "exposes an error counter that recorded the failing requests (Errors)" do
    expect(body).to match(/http_request_errors_total\{[^}]*route="\/checkout\/fail"[^}]*\}\s+[1-9]/)
  end

  # RED: Duration.
  it "exposes a request duration histogram (Duration)" do
    expect(body).to include("http_request_duration_seconds_bucket")
    expect(body).to include("http_request_duration_seconds_count")
    expect(body).to match(/http_request_duration_seconds_bucket\{[^}]*le="[^"]+"[^}]*\}/)
  end

  # USE: Saturation.
  it "exposes a worker queue-depth gauge (USE saturation)" do
    expect(body).to include("worker_queue_depth")
    expect(body).to match(/worker_queue_depth\s+\d/)
  end

  it "counted every checkout request it served" do
    count = body[/http_requests_total\{[^}]*route="\/checkout"[^}]*status="200"[^}]*\}\s+(\d+)/, 1]
    expect(count.to_i).to be >= 8
  end
end
