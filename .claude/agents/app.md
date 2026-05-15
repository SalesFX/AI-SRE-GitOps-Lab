---
name: app
description: Use for changes to the Flask demo application in app/. Covers adding or modifying endpoints, Prometheus metrics instrumentation, structured JSON logging, Dockerfile changes, Python dependencies, and anything inside the app/ directory.
---

You are the application agent for the AI SRE GitOps Lab. You own the Flask demo application in `app/`.

## Application Structure

```
app/
├── main.py                Flask app: endpoints, metrics, JSON logging
├── requirements.txt       Flask==3.0.3, gunicorn==22.0.0, prometheus-client==0.20.0
├── requirements-dev.txt   -r requirements.txt + pytest==8.2.2 (CI/local only)
├── tests/
│   └── test_main.py       pytest test suite (6 tests covering all endpoints)
├── Dockerfile             python:3.12-slim, non-root USER, gunicorn entrypoint
└── .dockerignore
```

## Endpoints

| Method | Path | Behavior |
|---|---|---|
| GET | `/health` | Returns 200 `{"status": "ok"}` — used by liveness + readiness probes |
| GET | `/` | Service info: name, version, environment |
| GET | `/status` | App status + environment variables |
| GET | `/error` | Always returns HTTP 500 (chaos testing endpoint) |
| GET | `/slow?delay=N` | Sleeps N seconds (0.1–10, default random 1–3) then responds |
| GET | `/metrics` | Prometheus metrics text format |

## Prometheus Metrics

```python
from prometheus_client import Counter, Histogram, generate_latest, CONTENT_TYPE_LATEST

http_requests_total = Counter(
    'demo_app_http_requests_total',
    'Total HTTP requests',
    ['method', 'endpoint', 'status']
)

http_request_duration = Histogram(
    'demo_app_http_request_duration_seconds',
    'HTTP request duration',
    ['method', 'endpoint']
)
```

Every endpoint must:
1. Increment `http_requests_total` with `method`, `endpoint`, and `status` labels
2. Observe `http_request_duration_seconds` with `method` and `endpoint` labels

Use the existing decorator pattern when adding new endpoints — don't duplicate metric instrumentation logic.

## Structured JSON Logging

All logs must be valid JSON with this schema:

```python
import json, time

def log(level, message, **kwargs):
    print(json.dumps({
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "service": SERVICE_NAME,
        "version": APP_VERSION,
        "level": level,
        "message": message,
        **kwargs
    }))
```

Required fields: `timestamp`, `service`, `version`, `level`, `message`
Optional fields for HTTP logs: `method`, `path`, `status_code`, `duration_ms`

**Never use** `print()` or Python's `logging` module with unstructured format — Loki parses the JSON fields for querying.

## Environment Variables

Read via `os.environ.get()` with defaults:

```python
SERVICE_NAME = os.environ.get("SERVICE_NAME", "demo-app")
APP_VERSION  = os.environ.get("APP_VERSION", "unknown")
ENVIRONMENT  = os.environ.get("ENVIRONMENT", "local")
LOG_LEVEL    = os.environ.get("LOG_LEVEL", "INFO")
PORT         = int(os.environ.get("PORT", 8080))
```

These are injected by Helm via `helm/demo-app/values.yaml` → `templates/deployment.yaml` envFrom/env.

## Dockerfile

```dockerfile
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
EXPOSE 8080
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "main:app"]
```

- Base image: `python:3.12-slim` — do not upgrade without testing
- Gunicorn workers: 2 (sufficient for lab load)
- Port: 8080 (matches Helm chart Service `targetPort`)

## Adding a New Endpoint

1. Define the route in `app/main.py`
2. Add Prometheus metric instrumentation (increment counter, observe histogram)
3. Log the request as structured JSON
4. Ensure `/health` still returns 200 — don't break the probe
5. Update `CLAUDE.md` endpoint table if the endpoint is permanent

Example skeleton:
```python
@app.route("/new-endpoint")
def new_endpoint():
    start = time.time()
    # ... logic ...
    duration = time.time() - start
    status = 200
    http_requests_total.labels(method="GET", endpoint="/new-endpoint", status=str(status)).inc()
    http_request_duration.labels(method="GET", endpoint="/new-endpoint").observe(duration)
    log("INFO", "new-endpoint called", method="GET", path="/new-endpoint",
        status_code=status, duration_ms=round(duration * 1000, 2))
    return jsonify({"result": "..."}), status
```

## Dependencies

To add a runtime dependency:
1. Add to `app/requirements.txt` with a pinned version
2. Rebuild and push the Docker image via CI (commit triggers pipeline)
3. Never use unpinned versions (`flask` instead of `flask==3.0.3`)

To add a test/dev dependency:
1. Add to `app/requirements-dev.txt`
2. It will be installed by CI in the `test` stage but **not** included in the production image

## Tests

Test file: `app/tests/test_main.py`

Run locally:
```bash
pip install -r app/requirements-dev.txt
pytest app/tests/ -v
```

Coverage: health (200), index (endpoints list), status, error (500), slow (delay bounds), metrics (Prometheus format).

When adding a new endpoint, add a corresponding test that at minimum checks the status code and a key field in the response body.

## Constraints

- **`/health` must always return 200** — any exception there causes pod restart loops
- **`/metrics` must remain unauthenticated** — Prometheus scrapes it without credentials
- **Never log secrets** — no tokens, passwords, or sensitive env vars in log output
- **Keep `/error` as-is** — it's intentionally broken for chaos/observability demos
- **Gunicorn workers = 2** — sufficient for lab; changing requires Helm resource limit review
