# frozen_string_literal: true

require "spec_helper"
require "json"

RSpec.describe "Structured logging" do
  # The app server writes stdout/stderr to tmp/puma.log; the JSON log lines
  # Telemetry.log emits land there.
  let(:log_lines) do
    File.readlines(File.join(ROOT, "tmp", "puma.log"))
        .filter_map do |line|
          JSON.parse(line)
        rescue JSON::ParserError
          nil
        end
  end

  it "emits structured JSON log lines" do
    expect(log_lines).not_to be_empty, "no JSON log lines found in the app output"
  end

  it "includes timestamp, level, and message on every log line" do
    checkout_logs = log_lines.select { |l| l["message"] == "checkout completed" }
    expect(checkout_logs).not_to be_empty
    checkout_logs.each do |l|
      expect(l).to include("timestamp", "level", "message")
      expect(l["level"]).to eq("info")
    end
  end

  it "correlates log lines with the active trace via trace_id" do
    correlated = log_lines.select { |l| l["message"] == "checkout completed" && l["trace_id"] }
    expect(correlated).not_to be_empty, "no log line carried a trace_id"
    correlated.each do |l|
      expect(l["trace_id"]).to match(/\A\h{32}\z/), "trace_id should be a 32-char hex trace id"
    end
  end

  it "logs the error path at error level" do
    errors = log_lines.select { |l| l["message"] == "checkout failed" }
    expect(errors).not_to be_empty
    expect(errors).to all(include("level" => "error"))
  end
end
