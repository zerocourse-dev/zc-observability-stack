# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Distributed tracing" do
  let(:spans) { Spans.all }

  def named(name)
    spans.select { |s| s[:name] == name }
  end

  it "exports a server span for the checkout request" do
    http = named("HTTP POST /checkout").first
    expect(http).not_to be_nil, "no HTTP POST /checkout span was exported to the collector"
    expect(http[:kind]).to eq("Server")
  end

  it "tags the request span with http.method and http.route attributes" do
    http = named("HTTP POST /checkout").first
    expect(http[:attributes]["http.method"]).to eq("POST")
    expect(http[:attributes]["http.route"]).to eq("/checkout")
  end

  it "nests the worker span under the request span (distributed trace)" do
    http = named("HTTP POST /checkout").first
    worker = named("worker.process").find { |w| w[:trace_id] == http[:trace_id] }
    expect(worker).not_to be_nil, "no worker.process span in the request's trace"
    expect(worker[:parent_id]).to eq(http[:id])
  end

  it "nests the external call under the worker span" do
    worker = named("worker.process").first
    notifier = named("notifier.send").find { |n| n[:trace_id] == worker[:trace_id] }
    expect(notifier).not_to be_nil, "no notifier.send span in the worker's trace"
    expect(notifier[:parent_id]).to eq(worker[:id])
    expect(notifier[:kind]).to eq("Client")
  end

  it "marks the external call span with its peer service" do
    notifier = named("notifier.send").first
    expect(notifier[:attributes]["peer.service"]).to eq("notifications-api")
  end

  it "keeps the whole request in one trace" do
    http = named("HTTP POST /checkout").first
    worker = named("worker.process").find { |w| w[:trace_id] == http[:trace_id] }
    notifier = named("notifier.send").find { |n| n[:trace_id] == http[:trace_id] }
    expect([http[:trace_id], worker[:trace_id], notifier[:trace_id]].uniq.size).to eq(1)
  end

  it "records an error span with an exception event on the failing route" do
    err = named("HTTP POST /checkout/fail").first
    expect(err).not_to be_nil, "no error span for the failing route"
    expect(err[:status]).to eq("Error")
    expect(err[:events]).to include("exception")
  end

  it "does not mark the happy-path request span as an error" do
    http = named("HTTP POST /checkout").first
    expect(http[:status]).not_to eq("Error")
  end
end
