# frozen_string_literal: true

require "sinatra/base"
require_relative "../lib/telemetry"
require_relative "../lib/metrics"
require_relative "../lib/worker"

# CheckoutApp — the instrumented web service.
#
#   GET  /up        -> health check
#   GET  /metrics   -> Prometheus exposition (Metrics.render)
#   POST /checkout  -> traced happy path (request span -> worker -> external)
#   POST /checkout/fail -> error path (error span + exception event, 500)
#
# Wire the before/after filters so every request is wrapped in a span,
# timed, and recorded into the RED metrics. On the fail route, mark the
# span error and record the exception.
class CheckoutApp < Sinatra::Base
  set :environment, :production
  disable :show_exceptions
  disable :raise_errors

  # TODO: open the request span + start the timer. Keep it in @otel_span so
  # finish_request can close it.
  def instrument_request
    raise NotImplementedError, "CheckoutApp#instrument_request"
  end

  # TODO: close the span, set http.status_code, record the exception +
  # error status on the fail route, and call Metrics.record_request.
  def finish_request
    raise NotImplementedError, "CheckoutApp#finish_request"
  end

  # These filters call your instrumentation. Until you implement it they
  # no-op (rescued) so the server still serves requests — the specs then
  # fail on the missing spans/metrics, guiding you to the work.
  before do
    begin
      instrument_request
    rescue NotImplementedError
      nil
    end
  end
  after do
    begin
      finish_request
    rescue NotImplementedError
      nil
    end
  end

  get "/up" do
    "ok"
  end

  get "/metrics" do
    content_type "text/plain; version=0.0.4"
    Metrics.render
  end

  post "/checkout" do
    order_id = params["order_id"] || "order-1"
    Worker.process(order_id)
    Telemetry.log("info", "checkout completed", order_id: order_id)
    status 200
    "processed #{order_id}"
  end

  post "/checkout/fail" do
    Telemetry.log("error", "checkout failed", order_id: params["order_id"])
    @otel_error = RuntimeError.new("payment gateway timeout")
    halt 500, "error"
  end
end
