# Full Observability Stack

The observability capstone: instrument a service with OpenTelemetry, prove
its traces and metrics flow through a real collector and Prometheus, and
ship the dashboards, alerts, SLOs, and runbook that make it operable.

You work on a small **checkout service** (`app/checkout_app.rb`, a Sinatra
app) that fans a request out to a simulated background worker and an
external dependency — enough shape to demonstrate a *distributed* trace:

```
HTTP POST /checkout   (server span)
  └─ worker.process    (internal span)
       └─ notifier.send (client span → external API)
```

## What you build

Replace the `NotImplementedError` stubs and the `<!-- TODO -->` templates:

| File | What it does |
|------|--------------|
| `lib/telemetry.rb` | Configure the OTel SDK + OTLP exporter; expose a tracer and a structured JSON logger that carries the active `trace_id` |
| `lib/metrics.rb` | RED metrics (request rate, errors, duration histogram) + a USE saturation gauge, in Prometheus format |
| `lib/worker.rb` | The worker + external-call spans, nested under the request span |
| `app/checkout_app.rb` | The request filter that opens the span, times the request, records RED metrics, and marks errors |
| `dashboards/red_dashboard.json` | Grafana RED dashboard (Rate / Errors / Duration) |
| `dashboards/use_dashboard.json` | Grafana USE dashboard (Utilization / Saturation / Errors) |
| `alerts/alerts.yml` | Prometheus alerts: p99 latency > 500ms, error rate > 1%, with escalation |
| `docs/SLO.md` | SLIs, SLO targets, and the error budget |
| `docs/RUNBOOK.md` | Incident-response runbook the alerts link to |
| `load/script.js` | k6 load test whose thresholds mirror the SLOs |

## Running it

You need **Docker** and **Ruby 4.0**.

```bash
docker compose up -d --wait   # OTel collector + Prometheus
bundle install
bundle exec rspec             # boots the app, drives it, checks everything
```

The specs boot the app under Puma, send a batch of requests, then verify:

- **Traces** — spans reach the collector with the right parent/child
  nesting and an error span on the failing route (read back from the
  collector's debug output).
- **Metrics** — the `/metrics` endpoint exposes the RED trio and the USE
  gauge, and **Prometheus actually scrapes them** (queried through the
  Prometheus HTTP API).
- **Logs** — structured JSON lines carry a `trace_id` for correlation.
- **Artifacts** — dashboards, alerts, SLO doc, runbook, and k6 script are
  complete and consistent with the metrics the app emits.

## The written half (AI-reviewed)

`docs/SLO.md` and `docs/RUNBOOK.md` are graded on substance, not just
structure: real SLIs, an honest error-budget calculation, and a runbook an
on-call engineer could actually follow. The k6 load test and a
distributed-tracing flame-graph reading round out the submission.

## How the collector is wired (infrastructure — don't edit)

The app exports OTLP to the collector (`otel/collector-config.yaml`), which
prints spans to stdout; the specs read them back from the container logs.
Prometheus (`prometheus/prometheus.yml`) scrapes the app's `/metrics` over
`host.docker.internal`. All of this is in `docker-compose.yml`.
