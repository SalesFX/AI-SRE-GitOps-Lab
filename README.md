# AI SRE GitOps Lab

Lab GitOps local simulando um ambiente SRE similar ao de produção. O objetivo é demonstrar um fluxo completo de engenharia de confiabilidade: do commit ao deploy automatizado, com observabilidade, chaos engineering e rollback.

## O que este projeto demonstra

- Pipeline CI/CD completo com lint, testes, análise de segurança e build de imagem
- Entrega contínua GitOps com ArgoCD (deploy automático ao atualizar o Helm chart)
- Registry privado de containers com Harbor
- Observabilidade com métricas (Prometheus + Grafana) e logs (Loki + Alloy)
- Simulação de falhas e rollback automatizado via Helm

> A aplicação demo é uma API REST em Python/Flask sem interface visual. O foco do projeto é a infraestrutura e o fluxo DevOps/SRE ao redor dela.

## Stack

| Componente | Função |
|---|---|
| GitLab CE | Controle de versão + CI/CD |
| ArgoCD | Entrega contínua GitOps |
| Harbor | Registry privado de containers |
| Kind | Cluster Kubernetes local |
| Helm | Empacotamento e versionamento da aplicação |
| Prometheus + Grafana | Métricas + dashboards |
| Loki + Alloy | Agregação e visualização de logs |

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

O Harbor roda em HTTP. Adicione o registry como insecure no Docker daemon antes de iniciar o lab.

No Docker Desktop: **Settings → Docker Engine**, adicione ao JSON:

```json
"insecure-registries": ["host.docker.internal:8088", "localhost:8088"]
```

Clique em **Apply & Restart**.

## Estrutura do projeto

```
.
├── app/                  # Aplicação demo (Python/Flask)
│   ├── main.py           # Endpoints: /, /health, /status, /slow, /error, /metrics
│   ├── tests/            # Testes pytest
│   ├── Dockerfile
│   ├── requirements.txt
│   └── requirements-dev.txt
├── helm/demo-app/        # Helm chart da aplicação
├── argocd/               # Manifesto ArgoCD Application
├── harbor/               # Configuração do registry Harbor
├── monitoring/           # Valores Helm para Prometheus, Grafana, Loki, Alloy
├── kind/                 # Configuração do cluster Kind
├── scripts/              # Scripts auxiliares
│   ├── setup.sh          # Bootstrap completo do lab
│   ├── port-forward.sh   # Expõe todos os serviços localmente
│   ├── chaos.sh          # Simula falha na aplicação
│   └── rollback.sh       # Reverte para o release Helm anterior
├── .gitlab-ci.yml        # Pipeline CI/CD
└── Makefile              # Comandos de automação
```

## Início rápido

### 1. Provisionar o lab

```bash
make setup
```

Esse comando executa `scripts/setup.sh` na seguinte ordem:
1. Sobe o Harbor (registry) via Docker Compose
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
| Harbor | `http://localhost:8088` | `admin` / `Harbor12345` |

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

| Job | Stage | O que faz |
|---|---|---|
| `lint` | test | ruff check + format |
| `dependency-list` | test | lista dependências fixadas sem scan de rede |
| `sast` | test | análise estática com bandit |
| `helm-lint` | test | helm lint + dry-run de template |
| `dockerfile-lint` | test | hadolint no Dockerfile |
| `test` | test | pytest + cobertura ≥ 80% |
| `build` | build | docker build + push para o Harbor |
| `image-scan` | build | scan Trivy CRITICAL/HIGH |
| `update-helm-values` | deploy | atualiza tag da imagem no Helm via yq + git push |

O job `update-helm-values` faz um commit no repositório atualizando `helm/demo-app/values.yaml` com a nova tag da imagem. O ArgoCD detecta essa mudança e sincroniza automaticamente o deploy no cluster.

> Neste laboratório, o `values.yaml` é atualizado no mesmo repositório para simplificar a demonstração. Em ambientes produtivos, a prática recomendada é separar o repositório da aplicação do repositório GitOps, onde ficam os manifests Helm/Kubernetes consumidos pelo ArgoCD.

> O smoke-test (verificação pós-deploy via `kubectl rollout status` + `/health`) foi omitido pois requer kubeconfig injetado no CI. Em produção, o kubeconfig seria disponibilizado via variável protegida no GitLab e o ArgoCD já realiza health checks nativos como camada de verificação.

## Chaos & rollback

Simule uma falha e reverta:

```bash
bash scripts/chaos.sh    # gera tráfego de erro e latência para demo no Grafana
bash scripts/rollback.sh # faz git revert do último commit e push — ArgoCD sincroniza automaticamente
```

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
make harbor       # sobe o Harbor via Docker Compose
make build        # build local da imagem Docker
make push         # push da imagem para o Harbor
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
