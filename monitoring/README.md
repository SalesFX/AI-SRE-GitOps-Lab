# Observability

The lab uses:

- Prometheus for metrics
- Loki for logs
- Grafana for dashboards
- Grafana Alloy for log collection

Install path:

```bash
make monitoring
```

Suggested demo flow:

```bash
curl http://demo.local/status
curl http://demo.local/slow?delay=3
curl http://demo.local/error
```

Then inspect:

- Argo CD application health
- Prometheus target for `demo-app`
- Loki logs filtered by `service="demo-app"`
- Grafana dashboard panels for request rate, latency and errors
