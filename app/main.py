import json
import logging
import os
import random
import time
from datetime import datetime, timezone

from flask import Flask, Response, jsonify, request
from prometheus_client import Counter, Histogram, generate_latest


APP_VERSION = os.getenv("APP_VERSION", "dev")
SERVICE_NAME = os.getenv("SERVICE_NAME", "demo-app")

app = Flask(__name__)

logging.basicConfig(level=os.getenv("LOG_LEVEL", "INFO"))
logger = logging.getLogger(SERVICE_NAME)

REQUEST_COUNT = Counter(
    "demo_app_http_requests_total",
    "Total HTTP requests",
    ["method", "endpoint", "status"],
)
REQUEST_LATENCY = Histogram(
    "demo_app_http_request_duration_seconds",
    "HTTP request latency",
    ["method", "endpoint"],
)


def log_event(level, message, **fields):
    record = {
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "service": SERVICE_NAME,
        "version": APP_VERSION,
        "level": level,
        "message": message,
        **fields,
    }
    getattr(logger, level.lower())(json.dumps(record))


@app.before_request
def before_request():
    request._started_at = time.time()


@app.after_request
def after_request(response):
    endpoint = request.path
    duration = time.time() - getattr(request, "_started_at", time.time())
    REQUEST_COUNT.labels(request.method, endpoint, response.status_code).inc()
    REQUEST_LATENCY.labels(request.method, endpoint).observe(duration)
    log_event(
        "info",
        "request completed",
        method=request.method,
        path=endpoint,
        status=response.status_code,
        duration_ms=round(duration * 1000, 2),
    )
    return response


@app.get("/health")
def health():
    return jsonify(
        {"status": "healthy", "service": SERVICE_NAME, "version": APP_VERSION}
    )


@app.get("/")
def index():
    return jsonify(
        {
            "service": SERVICE_NAME,
            "version": APP_VERSION,
            "message": "AI SRE GitOps Lab demo application",
            "endpoints": ["/health", "/status", "/slow?delay=2", "/error", "/metrics"],
        }
    )


@app.get("/status")
def status():
    return jsonify(
        {
            "service": SERVICE_NAME,
            "version": APP_VERSION,
            "environment": os.getenv("ENVIRONMENT", "local"),
            "time": datetime.now(timezone.utc).isoformat(),
        }
    )


@app.get("/error")
def error():
    log_event("error", "simulated application error", path=request.path)
    return jsonify({"status": "error", "message": "simulated failure"}), 500


@app.get("/slow")
def slow():
    delay = float(request.args.get("delay", random.choice([1, 2, 3])))
    delay = min(max(delay, 0.1), 10)
    time.sleep(delay)
    return jsonify({"status": "ok", "delay_seconds": delay})


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), mimetype="text/plain")


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.getenv("PORT", "8080")))  # nosec B104
