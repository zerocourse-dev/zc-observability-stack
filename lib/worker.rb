# frozen_string_literal: true

require_relative "telemetry"
require_relative "metrics"

# Worker — a simulated background job. Processes inside a CHILD span of the
# request span, so the trace shows request -> worker -> external call.
module Worker
  module_function

  # Open a "worker.process" span (child of the current span), set the
  # saturation gauge, then call Notifier.notify inside it.
  # @return [Hash]
  def process(order_id)
    raise NotImplementedError, "Worker.process"
  end
end

# Notifier — an external HTTP dependency stand-in.
module Notifier
  module_function

  # Open a "notifier.send" CLIENT span (child of the worker span), set a
  # peer.service attribute, simulate latency. @return [Boolean]
  def notify(order_id)
    raise NotImplementedError, "Notifier.notify"
  end
end
