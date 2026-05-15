# AI SRE GitOps Lab

Local portfolio lab demonstrating a complete Kubernetes GitOps workflow with production-grade observability and AI-assisted incident response.

## Architecture

```
GitLab.com push
  → GitLab Runner (local, tag: local)
  → Docker build → push to localhost:8088/demo/demo-app:<commit-sha>
  → yq updates helm/demo-app/values.yaml (image.tag)
  → Argo CD detects Git change → syncs to kind cluster
  → Prometheus + Loki + Grafana collect metrics and logs
```

**Runtime flow:**
```
curl demo.local → NGINX Ingress → demo-app Service (demo ns) → Flask pods (2x)
                                                              ↓
                                          Alloy → Loki (logs)
                                          Prometheus → Grafana (metrics)
```

## Stack

| Layer | Technology |
|---|---|
| Cluster | kind (1 control-plane + 2 workers) |
| App | Flask 3.0.3 + Gunicorn (Python 3.12) |
| Packaging | Helm 3 (chart: helm/demo-app) |
| GitOps | Argo CD (auto-sync, prune, self-heal) |
| Registry | Docker registry:2.8.3 on localhost:8088 (HTTP) |
| Ingress | NGINX ingress-controller |
| Metrics | Prometheus (kube-prometheus-stack) + ServiceMonitor |
| Logs | Grafana Loki (SingleBinary) + Grafana Alloy |
| Dashboards | Grafana (admin/admin) |
| CI/CD | GitLab CI (.gitlab-ci.yml) |

## Key Directories

```
app/                        Flask demo application
app/tests/                  pytest test suite (requirements-dev.txt)
helm/demo-app/              Kubernetes Helm chart
argocd/                     Argo CD Application manifest
kind/                       Local cluster config
harbor/                     Container registry (Docker Compose)
monitoring/
  prometheus/values.yaml    kube-prometheus-stack Helm values
  loki/values.yaml          Loki Helm values
  alloy/values.yaml         Alloy Helm values
  grafana/dashboards/       Grafana dashboard ConfigMaps
scripts/                    Operational scripts (setup, port-forward, chaos, rollback)
.ai/                        AI operational context (runbooks, prompts, standards)
.gitlab-ci.yml              CI pipeline: test → build → update-helm-values
Makefile                    Automation targets
```

## Application Endpoints

| Endpoint | Purpose |
|---|---|
| `GET /health` | Liveness and readiness probe |
| `GET /` | Service info |
| `GET /status` | App + environment status |
| `GET /error` | Simulated HTTP 500 (chaos testing) |
| `GET /slow?delay=N` | Simulated latency 0.1–10s |
| `GET /metrics` | Prometheus metrics |

## Operational Standards (non-negotiable)

- **No `latest` image tags** — always use commit SHA or explicit semver
- **Git is source of truth** — prefer Helm values changes + Argo CD sync over `kubectl apply`
- **Explain before changing** infrastructure or cluster state
- **Never delete** Kubernetes resources without explicit operator request
- **Always check** pod health, rollout status, logs, and metrics before proposing a fix
- **Preserve** resource requests, limits, liveness and readiness probes
- **Structured JSON logs** — all app logs must use the existing JSON format
- **Immutable tags** — registry image at `localhost:8088/demo/demo-app:<sha>`

## Common Commands

```bash
# Full lab bootstrap (alternative to manual make targets below)
./scripts/setup.sh

# Cluster lifecycle
make cluster        # Create kind cluster
make ingress        # Install NGINX ingress
make argocd         # Install Argo CD
make monitoring     # Install observability stack
make harbor         # Start Docker registry
make destroy        # Delete kind cluster

# Status
make status

# Manual deploy (bypasses Argo CD — use only for local testing)
make deploy

# Observability port-forwards (all at once)
./scripts/port-forward.sh
# Or individually:
kubectl port-forward -n argocd svc/argocd-server 8080:80
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80

# Chaos / demo traffic generation
./scripts/chaos.sh --rounds 30

# Rollback via GitOps
./scripts/rollback.sh           # reverts HEAD
./scripts/rollback.sh <sha>     # reverts specific commit

# Registry health
curl http://localhost:8088/v2/

# Run tests locally
pip install -r app/requirements-dev.txt
pytest app/tests/ -v
```

## Local Access

Add to `C:\Windows\System32\drivers\etc\hosts`:
```
127.0.0.1 demo.local
127.0.0.1 harbor.local
```

Docker Desktop → Settings → Docker Engine:
```json
{ "insecure-registries": ["localhost:8088"] }
```

## Agent Index

Specialized sub-agents live in `.claude/agents/`. Use them by delegating tasks:

| Agent | Responsibility |
|---|---|
| `sre` | Incident response, troubleshooting, root-cause analysis |
| `gitops` | Argo CD operations, sync, drift, rollback via Git |
| `infra` | Kubernetes resources, Helm chart authoring, kind cluster |
| `observability` | Prometheus metrics, Loki logs, Grafana dashboards, Alloy |
| `cicd` | GitLab CI pipeline, Docker build/push, Helm values update |
| `app` | Flask application code, endpoints, metrics, structured logging |

## Environment Variables (app)

| Variable | Default | Set By |
|---|---|---|
| `SERVICE_NAME` | `demo-app` | Helm |
| `APP_VERSION` | image tag | Helm |
| `ENVIRONMENT` | `local` | Helm |
| `LOG_LEVEL` | `INFO` | Helm |
| `PORT` | `8080` | Helm |

## CI/CD Requirements

- GitLab Runner running locally with tag `local`, executor: shell
- Host tools: Docker, Python 3, Git, yq, kubectl, curl
- GitLab variable `GITLAB_TOKEN` with `write_repository` scope
- Docker Desktop configured with insecure registry `localhost:8088`
- Trivy and hadolint are downloaded at runtime — no pre-install required

## Pipeline Stages

```
test (all branches, parallel jobs)
  lint              ruff check + format check
  dependency-scan   pip-audit CVEs on requirements.txt        → artifact: pip-audit-report.json
  sast              bandit SAST (allow_failure)               → artifact: bandit-report.json
  helm-lint         helm lint + helm template
  dockerfile-lint   hadolint (allow_failure)
  test              pytest --cov ≥80%                         → artifact: coverage.xml

build (main only)
  build             docker build + push (SHA tag + latest)
  image-scan        trivy CRITICAL/HIGH scan (needs: build)   → artifact: trivy-report.json
                    ↑ SECURITY GATE — blocks deploy on failure

deploy (main only)
  update-helm-values  yq + git commit [skip ci] (needs: image-scan)

verify (main only)
  smoke-test        kubectl rollout status + curl /health
```

## Testing

- Test suite: `app/tests/test_main.py` (pytest)
- Dev dependencies: `app/requirements-dev.txt` (includes `pytest==8.2.2`)
- CI runs: `pytest app/tests/ -v` in the `test` stage on every branch
- Production image does **not** include `requirements-dev.txt`
