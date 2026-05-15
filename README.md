# AI SRE GitOps Lab

Lab GitOps local simulando um ambiente SRE similar ao de produção. O objetivo é demonstrar um fluxo completo de engenharia de confiabilidade: do commit ao deploy automatizado, com observabilidade, chaos engineering e rollback.

> A aplicação demo é uma API REST em Python/Flask sem interface visual. O foco do projeto é a infraestrutura e o fluxo DevOps/SRE ao redor dela.

## O que este projeto demonstra

- Pipeline CI/CD completo com lint, testes, análise de segurança e build de imagem
- Entrega contínua GitOps com ArgoCD (deploy automático ao atualizar o Helm chart)
- Registry privado de containers com Docker Registry v2
- Observabilidade com métricas (Prometheus + Grafana) e logs (Loki + Alloy)
- Simulação de falhas e rollback automatizado via GitOps

## Stack

| Componente | Função | Por que no lab | Em produção |
|---|---|---|---|
| GitLab.com | Controle de versão + CI/CD | Ambiente completo sem custo para projetos públicos | GitLab self-hosted, GitHub Actions, etc |
| ArgoCD | Entrega contínua GitOps | Leve, fácil de instalar no Kind | Mesmo — é padrão de mercado |
| Docker Registry v2 | Registry de containers | Simples, sem UI, zero overhead | Harbor, ECR, GCR, Artifact Registry |
| Kind | Cluster Kubernetes local | Sobe em segundos, sem custo | EKS, GKE, AKS, OKE |
| Helm | Empacotamento da aplicação | Mesmo — é padrão de mercado | Mesmo |
| Prometheus + Grafana | Métricas + dashboards | Mesmo stack usado em produção | Mesmo, ou managed (Grafana Cloud) |
| Loki + Alloy | Agregação de logs | Mesmo stack usado em produção | Mesmo, ou managed (Grafana Cloud) |

## Screenshots

### Pipeline CI/CD verde

![Pipeline verde](docs/screenshots/gitlab-pipeline-green.png)

Todos os jobs passando. O pipeline roda a cada push na branch `main`.

### Build e push da imagem

![Job build](docs/screenshots/gitlab-job-build-push.png)

O job `build` constrói a imagem Docker e faz push para o registry local com a tag do commit SHA.

### ArgoCD — app sincronizada

![ArgoCD synced](docs/screenshots/argocd-app-synced.png)

O ArgoCD detecta a mudança no `values.yaml` e sincroniza automaticamente o deploy no cluster.

### ArgoCD — árvore de recursos

![ArgoCD resource tree](docs/screenshots/argocd-resource-tree.png)

Visão completa dos recursos Kubernetes gerenciados pelo ArgoCD: Deployment, Service, Ingress e ServiceMonitor.

### Cluster — nodes e pods

![Nodes](docs/screenshots/kubectl-nodes.png)

![Pods demo](docs/screenshots/kubectl-pods-demo.png)

![Pods all](docs/screenshots/kubectl-get-pods-A.png)

### Grafana — baseline (operação normal)

![Grafana baseline](docs/screenshots/grafana-dashboard-baseline.png)

Dashboard com error rate zero, latência baixa, pods e nodes verdes.

### Grafana — chaos (falha simulada)

![Grafana chaos](docs/screenshots/grafana-chaos-error-spike.png)

Error rate subindo para vermelho após rodar `scripts/chaos.sh`. O painel usa thresholds: verde < 1%, amarelo < 5%, vermelho ≥ 5%.

![Grafana normalizing](docs/screenshots/grafana-chaos-normalizing.png)

Error rate caindo após parar o chaos.

### Grafana — recuperado após rollback

![Grafana recovered](docs/screenshots/grafana-chaos-recovered.png)

Sistema normalizado após o rollback. Error rate zerado, tudo verde.

---

## Pré-requisitos

Instale as ferramentas abaixo antes de começar:

| Ferramenta | Versão mínima | Instalação |
|---|---|---|
| Docker Desktop | 24+ | https://docs.docker.com/get-docker/ |
| Kind | 0.23+ | https://kind.sigs.k8s.io/docs/user/quick-start/#installation |
| kubectl | 1.29+ | https://kubernetes.io/docs/tasks/tools/ |
| Helm | 3.15+ | https://helm.sh/docs/intro/install/ |
| make | qualquer | Incluído no Linux/macOS. Windows: via [chocolatey](https://chocolatey.org/) (`choco install make`) |

> No Windows, execute os comandos no Git Bash ou WSL2.

### Configurar o Docker para o registry HTTP

O registry roda em HTTP. Adicione-o como insecure no Docker daemon antes de iniciar o lab.

No Docker Desktop: **Settings → Docker Engine**, adicione ao JSON:

```json
"insecure-registries": ["host.docker.internal:8088", "localhost:8088"]
```

Clique em **Apply & Restart**.

> Em produção, o registry sempre rodaria com TLS. O HTTP é uma simplificação do lab para evitar a geração e configuração de certificados locais.

## Estrutura do projeto

```
.
├── .ai/                  # Contexto para assistentes de IA (arquitetura, glossário, runbooks)
├── .claude/agents/       # Agentes especializados para o Claude (cicd, sre, infra, etc)
├── app/                  # Aplicação demo (Python/Flask)
│   ├── main.py           # Endpoints: /, /health, /status, /slow, /error, /metrics
│   ├── tests/            # Testes pytest
│   ├── Dockerfile
│   ├── requirements.txt
│   └── requirements-dev.txt
├── helm/demo-app/        # Helm chart da aplicação
├── argocd/               # Manifesto ArgoCD Application
├── harbor/               # Configuração do registry (Docker Registry v2)
├── monitoring/           # Valores Helm para Prometheus, Grafana, Loki, Alloy
├── kind/                 # Configuração do cluster Kind
├── scripts/              # Scripts auxiliares
│   ├── setup.sh          # Bootstrap completo do lab
│   ├── port-forward.sh   # Expõe todos os serviços localmente
│   ├── chaos.sh          # Simula falha na aplicação
│   └── rollback.sh       # Reverte para o release Helm anterior
├── .gitlab-ci.yml        # Pipeline CI/CD
├── CLAUDE.md             # Contexto geral do projeto para o Claude
└── Makefile              # Comandos de automação
```

> As pastas `.ai/` e `.claude/` contêm contexto para assistentes de IA usados durante o desenvolvimento do lab. Não fazem parte do fluxo de deploy — podem ser ignoradas para fins de execução do projeto.

## Início rápido

### 1. Provisionar o lab

```bash
make setup
```

Esse comando executa `scripts/setup.sh` na seguinte ordem:
1. Sobe o registry via Docker Compose
2. Cria o cluster Kind
3. Instala o NGINX Ingress Controller
4. Instala o ArgoCD
5. Instala a stack de monitoramento (Prometheus, Loki, Alloy, Grafana)
6. Aplica o manifesto ArgoCD Application

### 2. Configurar o arquivo hosts

Adicione a entrada abaixo no seu arquivo hosts para acessar a aplicação pelo domínio:

- **Linux/macOS:** `/etc/hosts`
- **Windows:** `C:\Windows\System32\drivers\etc\hosts`

```
127.0.0.1 demo.local
```

### 3. Expor os serviços localmente

```bash
make port-forward
```

### 4. Acessar os serviços

| Serviço | URL | Credenciais padrão |
|---|---|---|
| Aplicação | `http://demo.local` | — |
| ArgoCD | `http://localhost:8080` | `admin` / senha gerada (veja abaixo) |
| Grafana | `http://localhost:3000` | `admin` / `admin` |
| Prometheus | `http://localhost:9090` | — |
| AlertManager | `http://localhost:9093` | — |
| Registry | `http://localhost:8088` | — |

Para obter a senha inicial do ArgoCD:

```bash
kubectl get secret argocd-initial-admin-secret -n argocd \
  -o jsonpath="{.data.password}" | base64 -d
```

## Pipeline CI/CD

O pipeline é disparado a cada push na branch `main` e segue o fluxo:

```
test → build → deploy
```

| Job | Stage | O que faz | Em produção |
|---|---|---|---|
| `lint` | test | ruff check + format | Mesmo |
| `dependency-list` | test | lista dependências fixadas sem scan de rede | `pip-audit` contra OSV |
| `sast` | test | análise estática com bandit | Mesmo + GitLab SAST nativo |
| `helm-lint` | test | helm lint + dry-run de template | Mesmo |
| `dockerfile-lint` | test | hadolint no Dockerfile | Mesmo |
| `test` | test | pytest + cobertura ≥ 80% | Mesmo |
| `build` | build | docker build + push para o registry | Mesmo, com DinD privilegiado |
| `image-scan` | build | scan Trivy CRITICAL/HIGH | Mesmo, com `--exit-code 1` bloqueando deploy |
| `update-helm-values` | deploy | atualiza tag da imagem no Helm via yq + git push | Push para repo GitOps separado |

O job `update-helm-values` faz um commit no repositório atualizando `helm/demo-app/values.yaml` com a nova tag da imagem. O ArgoCD detecta essa mudança e sincroniza automaticamente o deploy no cluster.

> Neste laboratório, o `values.yaml` é atualizado no mesmo repositório para simplificar a demonstração. Em ambientes produtivos, a prática recomendada é separar o repositório da aplicação do repositório GitOps, onde ficam os manifests Helm/Kubernetes consumidos pelo ArgoCD.

> O smoke-test (verificação pós-deploy via `kubectl rollout status` + `/health`) foi omitido pois requer kubeconfig injetado no CI. Em produção, o kubeconfig seria disponibilizado via variável protegida no GitLab e o ArgoCD já realiza health checks nativos como camada de verificação.

## Chaos & rollback

Simule uma falha e reverta:

```bash
bash scripts/chaos.sh --rounds 50  # gera tráfego de erro e latência para demo no Grafana
bash scripts/rollback.sh           # faz git revert do último commit e push — ArgoCD sincroniza automaticamente
```

O `rollback.sh` faz um `git revert` do último commit e push para o repositório. O ArgoCD detecta a mudança e sincroniza o deploy com a versão anterior — sem intervenção manual no cluster.

> Em produção, o rollback seria feito da mesma forma via GitOps, ou via `helm rollback` diretamente no cluster em situações de emergência.

## Monitoramento

Dashboards são provisionados automaticamente a partir de `monitoring/grafana/dashboards/`.

Métricas expostas pela aplicação em `/metrics` (formato Prometheus):
- `demo_app_http_requests_total` — total de requisições por método, endpoint e status
- `demo_app_http_request_duration_seconds` — latência das requisições

## Comandos disponíveis

```bash
make setup        # provisiona tudo do zero
make port-forward # expõe os serviços localmente
make cluster      # cria apenas o cluster Kind
make ingress      # instala o NGINX Ingress Controller
make argocd       # instala o ArgoCD
make monitoring   # instala Prometheus, Loki, Alloy, Grafana
make harbor       # sobe o registry via Docker Compose
make build        # build local da imagem Docker
make push         # push da imagem para o registry
make deploy       # deploy manual via Helm
make status       # exibe estado do cluster (nodes, pods, apps ArgoCD)
make destroy      # remove o cluster Kind
```

## Configuração do GitLab Runner

O runner local deve ser configurado com o executor `docker` e o socket do Docker montado como volume. Sem isso, o job `build` falha ao tentar conectar no daemon Docker.

No `config.toml` do runner:

```toml
[runners.docker]
  privileged = false
  volumes = ["/var/run/docker.sock:/var/run/docker.sock", "/cache"]
```

> O pipeline usa Docker socket binding em vez de Docker-in-Docker (DinD) porque o runner local não sobe o serviço `docker:dind` corretamente sem modo privilegiado. Em produção com runners gerenciados, DinD com `privileged = true` é a abordagem recomendada.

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
