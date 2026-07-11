# frozen_string_literal: true

# Reads the spans the OTel collector printed to its container logs (the
# debug exporter, detailed verbosity) and parses them into simple span
# hashes the specs assert on: name, id, parent_id, trace_id, kind, status,
# attributes, events.
#
# Reading from `docker compose logs` keeps the test independent of
# volume-mount behaviour and works identically locally and in CI.
module Spans
  ROOT = File.expand_path("../..", __dir__)

  module_function

  def raw_logs
    `cd #{ROOT} && docker compose logs --no-log-prefix otel-collector 2>/dev/null`
  end

  def all
    parse(raw_logs)
  end

  # Wait until a span named `name` appears (the collector batches with a
  # short timeout, so spans land within a second or two of the request).
  def wait_for(name, timeout: 20)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    loop do
      found = all.select { |s| s[:name] == name }
      return found if found.any?
      break if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 0.5
    end
    []
  end

  # Parse the detailed debug-exporter output into span hashes. Each span is
  # a block whose lines are 4-space-indented "Field : value" pairs, with
  # attributes ("     -> k: Type(v)") and SpanEvents following.
  def parse(text)
    spans = []
    current = nil
    in_events = false

    text.each_line do |line|
      line = line.rstrip

      if line =~ /^Span #\d+/
        spans << current if current
        current = new_span
        in_events = false
        next
      end
      next unless current

      case line
      when /^ResourceSpans #\d+/, /^ScopeSpans #\d+/
        # boundary — flush the current span so it isn't merged with the next
        spans << current
        current = nil
      when /^\s+Trace ID\s+:\s+(\h+)/
        current[:trace_id] = Regexp.last_match(1)
      when /^\s+Parent ID\s+:\s*(\h*)/
        current[:parent_id] = Regexp.last_match(1).to_s
      when /^\s+ID\s+:\s+(\h+)/
        current[:id] = Regexp.last_match(1)
      when /^\s+Name\s+:\s+(.*)/
        current[:name] = Regexp.last_match(1)
      when /^\s+Kind\s+:\s+(.*)/
        current[:kind] = Regexp.last_match(1)
      when /^\s+Status code\s+:\s+(.*)/
        current[:status] = Regexp.last_match(1)
      when /^SpanEvent #\d+/
        in_events = true
      when /^\s+->\s+Name:\s+(.*)/
        current[:events] << Regexp.last_match(1) if in_events
      when /^\s+->\s+([\w.]+):\s+\w+\((.*)\)$/
        current[:attributes][Regexp.last_match(1)] = Regexp.last_match(2) unless in_events
      end
    end
    spans << current if current
    spans.uniq { |s| [s[:trace_id], s[:id]] }.reject { |s| s[:id].nil? }
  end

  def new_span
    { trace_id: nil, parent_id: "", id: nil, name: nil, kind: nil,
      status: "Unset", attributes: {}, events: [] }
  end
end
