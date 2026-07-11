# frozen_string_literal: true

require "spec_helper"
require "json"
require "yaml"

RSpec.describe "Observability artifacts" do
  def read(path) = File.read(File.join(ROOT, path))
  def json(path) = JSON.parse(read(path))

  describe "RED dashboard (dashboards/red_dashboard.json)" do
    let(:dash) { json("dashboards/red_dashboard.json") }
    let(:titles) { dash["panels"].map { |p| p["title"].to_s.downcase } }

    it "is valid Grafana dashboard JSON" do
      expect(dash).to include("title", "panels")
      expect(dash["panels"]).to be_an(Array)
    end

    it "has a Rate, an Errors, and a Duration panel" do
      expect(titles).to include(a_string_matching(/rate/))
      expect(titles).to include(a_string_matching(/error/))
      expect(titles).to include(a_string_matching(/duration|latency/))
    end

    it "queries the app's actual metrics" do
      exprs = dash["panels"].flat_map { |p| (p["targets"] || []).map { |t| t["expr"] } }.join(" ")
      expect(exprs).to include("http_requests_total")
      expect(exprs).to include("http_request_duration_seconds_bucket")
    end
  end

  describe "USE dashboard (dashboards/use_dashboard.json)" do
    let(:dash) { json("dashboards/use_dashboard.json") }
    let(:titles) { dash["panels"].map { |p| p["title"].to_s.downcase } }

    it "has Utilization, Saturation, and Errors panels" do
      expect(titles).to include(a_string_matching(/utilization|busy/))
      expect(titles).to include(a_string_matching(/saturation|queue/))
      expect(titles).to include(a_string_matching(/error/))
    end

    it "graphs the worker saturation gauge" do
      exprs = dash["panels"].flat_map { |p| (p["targets"] || []).map { |t| t["expr"] } }.join(" ")
      expect(exprs).to include("worker_queue_depth")
    end
  end

  describe "alert rules (alerts/alerts.yml)" do
    let(:rules) do
      YAML.safe_load(read("alerts/alerts.yml"))["groups"].flat_map { |g| g["rules"] }
    end

    it "defines a p99 latency alert with the 500ms threshold" do
      latency = rules.find { |r| r["expr"].to_s.include?("histogram_quantile") }
      expect(latency).not_to be_nil
      expect(latency["expr"]).to include("0.99")
      expect(latency["expr"]).to match(/>\s*0?\.5\b/)
    end

    it "defines an error-rate alert with the 1% threshold" do
      err = rules.find { |r| r["expr"].to_s.include?("http_request_errors_total") }
      expect(err).not_to be_nil
      expect(err["expr"]).to match(/>\s*0?\.01\b/)
    end

    it "carries escalation metadata on each alert" do
      expect(rules).not_to be_empty, "no alert rules defined yet"
      rules.each do |r|
        meta = "#{r['labels']} #{r['annotations']}"
        expect(meta.downcase).to include("escalation")
      end
    end
  end

  describe "SLO doc (docs/SLO.md)" do
    let(:slo) { read("docs/SLO.md") }

    it "has no TODO markers left" do
      expect(slo).not_to include("<!-- TODO -->")
    end

    it "defines SLIs, SLO targets, and an error budget" do
      expect(slo).to match(/SLI/i)
      expect(slo).to match(/99\.9%|99%/)
      expect(slo.downcase).to include("error budget")
    end
  end

  describe "incident runbook (docs/RUNBOOK.md)" do
    let(:runbook) { read("docs/RUNBOOK.md") }

    it "has no TODO markers left" do
      expect(runbook).not_to include("<!-- TODO -->")
    end

    it "covers triage, the two alerts, and escalation with real content" do
      expect(runbook).not_to include("<!-- TODO -->")
      body = runbook.downcase
      expect(body).to include("triage")
      expect(body).to include("latency")
      expect(body).to include("error")
      expect(body).to include("escalation")
    end
  end

  describe "k6 load test (load/script.js)" do
    let(:script) { read("load/script.js") }
    # Strip comments so a TODO guidance comment can't satisfy the checks.
    let(:code) { script.gsub(%r{//.*$}, "").gsub(%r{/\*.*?\*/}m, "") }

    it "declares thresholds in the options" do
      expect(code).to include("thresholds")
    end

    it "asserts the latency and availability SLOs under load" do
      expect(code).to match(/p\(99\)<500/)
      expect(code).to match(/rate>0\.99/)
    end

    it "actually drives the checkout endpoints" do
      expect(code).to match(%r{/checkout})
      expect(code).to include("http.post")
    end
  end
end
