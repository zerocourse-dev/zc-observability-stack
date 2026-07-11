# frozen_string_literal: true

source "https://rubygems.org"

# The app: a small Sinatra service instrumented with OpenTelemetry.
gem "sinatra", "~> 4.2"
gem "puma", "~> 6.6"
gem "rackup", "~> 2.2"

# OpenTelemetry: traces exported over OTLP to the collector.
gem "opentelemetry-sdk", "~> 1.12"
gem "opentelemetry-exporter-otlp", "~> 0.34"

# Prometheus metrics exposed at /metrics and scraped by Prometheus.
gem "prometheus-client", "~> 4.2"

gem "rspec", "~> 3.13"
gem "rack-test", "~> 2.2"
