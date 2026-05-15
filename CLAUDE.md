# AI SRE GitOps Lab — Context for Claude

## What this project is
A local GitOps lab simulating a production-like SRE environment. Stack: GitLab CI, ArgoCD, Docker Registry v2, Kind (Kubernetes), Helm, Prometheus/Grafana/Loki/Alloy.

## Project structure
- `app/` — Python Flask demo app with tests
- `helm/demo-app/` — Helm chart deployed via ArgoCD
- `argocd/` — ArgoCD Application manifest
- `harbor/` — Local container registry setup (Docker Registry v2)
- `monitoring/` — Helm values for Prometheus, Grafana, Loki, Alloy
- `kind/` — Kind cluster config
- `scripts/` — Helper scripts (setup, chaos, rollback, port-forward)
- `.gitlab-ci.yml` — CI pipeline
- `.claude/agents/` — Agent-specific context files

## CI pipeline stages
1. `test` — lint (ruff), dependency-list, sast (bandit), helm-lint, dockerfile-lint, unit tests
2. `build` — Docker build + push to registry, image scan (Trivy)
3. `deploy` — update Helm values via yq + git push (triggers ArgoCD sync)
4. `verify` — smoke test (kubectl rollout + health check)

## Dependency scanning (lab simplification)
The `dependency-list` job only prints `requirements.txt` and `requirements-dev.txt` — no network calls, no CVE database queries.

In production, replace with:
```yaml
dependency-scan:
  script:
    - pip install pip-audit
    - pip-audit -r app/requirements.txt --format json -o pip-audit-report.json
```
`pip-audit` queries the OSV database and is slow in constrained lab environments, so it's intentionally omitted here.

## Key conventions
- Image tag = `$CI_COMMIT_SHORT_SHA`
- Registry: `host.docker.internal:8088` (Docker Registry v2, insecure)
- Namespace: `demo`
- ArgoCD syncs automatically on Helm values change
- `[skip ci]` on the Helm values commit to avoid loops

## Agents
See `.claude/agents/` for role-specific context: `app`, `cicd`, `gitops`, `infra`, `observability`, `sre`.
