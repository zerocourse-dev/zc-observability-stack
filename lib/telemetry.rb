# frozen_string_literal: true

require "opentelemetry/sdk"
require "opentelemetry/exporter/otlp"

# Telemetry — configures the OpenTelemetry tracer and exposes a tracer
# plus a structured JSON logger that correlates log lines with the active
# trace.
module Telemetry
  SERVICE_NAME = "checkout-service"

  module_function

  # Configure the OpenTelemetry SDK: set the service name and install a
  # BatchSpanProcessor with an OTLP exporter pointing at the collector
  # (ENV["OTEL_EXPORTER_OTLP_ENDPOINT"], default http://localhost:4318,
  # with /v1/traces appended). Must be idempotent.
  def configure!
    raise NotImplementedError, "Telemetry.configure!"
  end

  # The application tracer. @return [OpenTelemetry::Trace::Tracer]
  def tracer
    raise NotImplementedError, "Telemetry.tracer"
  end

  # Force batched spans out to the exporter (call at request end).
  def flush!
    raise NotImplementedError, "Telemetry.flush!"
  end

  # Emit one structured JSON log line to $stdout with at least "timestamp",
  # "level", "message", and "trace_id" (current span's hex trace id or nil).
  # @return [Hash] the record written
  def log(level, message, **fields)
    raise NotImplementedError, "Telemetry.log"
  end
end
