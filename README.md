# AI SRE GitOps Lab

Lab GitOps local simulando um ambiente SRE similar ao de produção.

## Stack

| Componente | Função |
|---|---|
| GitLab CE | Controle de versão + CI/CD |
| ArgoCD | Entrega contínua GitOps |
| Harbor | Registry de containers |
| Kind | Cluster Kubernetes local |
| Helm | Empacotamento de aplicações |
| Prometheus + Grafana | Métricas + dashboards |
| Loki + Alloy | Agregação de logs |

## Início rápido

```bash
make setup        # provisiona cluster Kind, Harbor, ArgoCD, stack de monitoramento
make port-forward # expõe os serviços localmente
```

Veja `scripts/setup.sh` para a sequência completa de bootstrap.

## Pipeline CI

```
test → build → deploy → verify
```

| Job | O que faz |
|---|---|
| `lint` | ruff check + format |
| `dependency-list` | lista dependências fixadas (veja nota abaixo) |
| `sast` | análise estática com bandit |
| `helm-lint` | helm lint + dry-run de template |
| `dockerfile-lint` | hadolint |
| `test` | pytest + cobertura ≥ 80% |
| `build` | docker build + push para o Harbor |
| `image-scan` | scan Trivy CRITICAL/HIGH |
| `update-helm-values` | patch yq + git push → sync ArgoCD |
| `smoke-test` | kubectl rollout + verificação /health |

## Scan de dependências

O job `dependency-list` apenas lista `requirements.txt` e `requirements-dev.txt` sem fazer chamadas de rede ou consultar bancos de CVEs. Isso mantém o lab rápido e funcional offline.

**Em produção**, substitua por um scan real:

```yaml
dependency-scan:
  stage: test
  image: python:3.12-slim
  allow_failure: true
  script:
    - pip install pip-audit
    - pip-audit -r app/requirements.txt --format json -o pip-audit-report.json
  artifacts:
    paths:
      - pip-audit-report.json
    when: always
```

`pip-audit` consulta o banco de vulnerabilidades [OSV](https://osv.dev). É preciso, mas lento em ambientes com restrições de rede — não adequado para um lab local.

## Chaos & rollback

```bash
bash scripts/chaos.sh    # simula falha
bash scripts/rollback.sh # reverte para o release Helm anterior
```

## Monitoramento

- Grafana: `http://localhost:3000`
- Prometheus: `http://localhost:9090`
- ArgoCD: `http://localhost:8080`
- Harbor: `http://localhost:8088`

Dashboards são provisionados automaticamente a partir de `monitoring/grafana/dashboards/`.
