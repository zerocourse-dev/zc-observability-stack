# frozen_string_literal: true

require "prometheus/client"
require "prometheus/client/formats/text"

# Metrics — the Prometheus instruments the app records and Prometheus
# scrapes from /metrics. You expose RED (rate/errors/duration) and at
# least one USE metric (a saturation gauge).
module Metrics
  module_function

  def registry
    raise NotImplementedError, "Metrics.registry"
  end

  # RED: counter (route+status), error counter, duration histogram.
  def record_request(route:, status:, duration_seconds:)
    raise NotImplementedError, "Metrics.record_request"
  end

  # USE saturation gauge — current work-queue depth.
  def set_queue_depth(depth)
    raise NotImplementedError, "Metrics.set_queue_depth"
  end

  # Prometheus text exposition format. @return [String]
  def render
    raise NotImplementedError, "Metrics.render"
  end
end
