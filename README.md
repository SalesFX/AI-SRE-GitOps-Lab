# AI SRE GitOps Lab

Laboratorio local de DevOps/SRE para portfolio, com Kubernetes, GitOps, CI/CD, Harbor, observabilidade e documentacao operacional preparada para uso com IA contextualizada.

## O Que Este Projeto Demonstra

- Workloads Kubernetes com Helm, probes e limites de recursos
- Entrega GitOps com Argo CD
- Publicacao local de imagens via Harbor em HTTP para uso em laboratorio
- Pipeline CI/CD usando GitLab Runner
- Observabilidade com Prometheus, Loki, Grafana e Alloy
- Documentacao operacional, runbooks e prompts preparados para assistencia com IA contextualizada

## Arquitetura

```txt
GitLab.com
  -> GitLab Runner local
  -> Docker build
  -> Registry local em localhost:8088
  -> Atualizacao do Helm values
  -> Argo CD
  -> kind cluster
  -> Aplicacao demo
  -> Prometheus + Loki
  -> Grafana
```

## Estrutura do Repositorio

```txt
app/                        Aplicacao Flask demo
app/tests/                  Testes com pytest
helm/demo-app/              Chart Helm da aplicacao
argocd/                     Application manifest do Argo CD
monitoring/
  prometheus/values.yaml    Valores do kube-prometheus-stack
  loki/values.yaml          Valores do Loki
  alloy/values.yaml         Valores do Alloy
  grafana/dashboards/       Dashboard ConfigMap do Grafana
harbor/                     Registry HTTP local (Docker Compose)
kind/                       Configuracao do cluster Kubernetes local
scripts/                    Scripts operacionais (setup, port-forward, chaos, rollback)
.ai/                        Contexto operacional preparado para IA
```

## Aplicacao Demo

Endpoints:

- `/health`: verificacao de saude
- `/status`: status da aplicacao e do ambiente
- `/error`: erro HTTP 500 simulado
- `/slow`: latencia simulada
- `/metrics`: metricas no formato Prometheus

## Hostnames Locais

Adicione estas entradas ao arquivo de hosts:

```txt
127.0.0.1 demo.local
127.0.0.1 harbor.local
```

No Windows, o arquivo normalmente fica em:

```txt
C:\Windows\System32\drivers\etc\hosts
```

## Harbor Em Modo HTTP

Este laboratorio usa um registry HTTP local em `localhost:8088` de forma intencional para simplificar o ambiente.
Ele e compativel com a API Docker Registry e atende o fluxo principal do projeto: build, push e pull de imagens pelo kind.

O Docker Desktop precisa permitir o registry inseguro:

```json
{
  "insecure-registries": ["localhost:8088"]
}
```

Reinicie o Docker Desktop depois de alterar as configuracoes do daemon.

Nota de producao: registries fora de um laboratorio local devem usar TLS e certificados confiaveis.

## Como Subir O Lab

Opcao rapida (automatiza todos os passos abaixo):

```bash
./scripts/setup.sh
```

Ou passo a passo:

```bash
make harbor
make cluster
make ingress
make argocd
make monitoring
```

Para deploy manual da aplicacao (sem Argo CD):

```bash
make build
make push
make deploy
```

O fluxo normal e via CI/CD: um push para o GitLab dispara o pipeline, que faz build, push e atualiza o `values.yaml`. O Argo CD sincroniza automaticamente.

## Acessos Locais

Aplicacao demo:

```txt
http://demo.local/
http://demo.local/health
http://demo.local/status
http://demo.local/slow?delay=2
http://demo.local/error
```

Caso `demo.local` ainda nao esteja no arquivo de hosts, teste pelo Ingress usando o header:

```bash
curl -H "Host: demo.local" http://localhost/
```

Registry HTTP local:

```txt
http://localhost:8088/v2/
```

Observacao: o compose atual sobe um registry HTTP simples, sem UI. A UI completa do Harbor fica como melhoria opcional, porque no Windows/WSL ela adiciona bastante complexidade de permissao, volume e networking.

Teste a aplicacao:

```bash
curl http://demo.local/health
curl http://demo.local/status
curl http://demo.local/slow?delay=2
curl http://demo.local/error
```

## Fluxo GitOps

1. O codigo e enviado para o GitLab.
2. O GitLab Runner faz o build da imagem Docker.
3. A imagem e enviada para `localhost:8088/demo/demo-app:<commit-sha>`.
4. O CI atualiza `helm/demo-app/values.yaml`.
5. O Argo CD sincroniza o cluster a partir do Git.

Alteracoes na aplicacao devem evitar `kubectl apply` manual. O Git deve ser a fonte da verdade.

O arquivo `.gitlab-ci.yml` espera um GitLab Runner local com a tag `local`.
O host do runner deve ter Docker, Python, Git e `yq` instalados, alem de conseguir acessar `localhost:8088`.

Repositorio GitLab usado pelo Argo CD:

```txt
https://gitlab.com/notsamuelsales/ai-sre-gitops-lab.git
```

Variavel obrigatoria no GitLab CI/CD:

```txt
GITLAB_TOKEN
```

O token precisa ter permissao de escrita no repositorio para o job atualizar `helm/demo-app/values.yaml`.
O commit automatico usa `[skip ci]` para evitar loop de pipeline.

Decisoes de laboratorio no pipeline (diferente de producao):

- `image-scan` (Trivy) usa `allow_failure: true` — em producao, CVEs CRITICAL/HIGH devem bloquear o deploy (`allow_failure: false`)
- `sast` (Bandit) usa `allow_failure: true` — em producao, avaliar os findings antes de liberar
- Registry HTTP sem TLS — em producao, usar registry com HTTPS e certificado confiavel

## Ideias Para Demonstrar No Portfolio

- Mostrar o Argo CD sincronizando a aplicacao a partir do Git.
- Rodar `./scripts/chaos.sh` e mostrar os paineis do Grafana subindo em tempo real.
- Chamar `/error` e investigar os logs no Loki com `{namespace="demo"} |= "ERROR"`.
- Chamar `/slow` e analisar a latencia no painel P95 do Grafana.
- Quebrar a tag da imagem e demonstrar troubleshooting de `ImagePullBackOff`.
- Fazer rollback com `./scripts/rollback.sh` e mostrar o Argo CD sincronizando o revert.
- Usar um assistente de IA com `.ai/runbook.md` e `.ai/troubleshooting.md` para investigar um incidente.

## Scripts Operacionais

| Script | O que faz |
|---|---|
| `./scripts/setup.sh` | Bootstrap completo: registry → cluster → ingress → Argo CD → monitoring |
| `./scripts/port-forward.sh` | Abre todos os port-forwards em background (Argo CD, Grafana, Prometheus, AlertManager) |
| `./scripts/chaos.sh` | Gera trafego de erro e latencia para demo no Grafana |
| `./scripts/rollback.sh` | Rollback via `git revert` + push, aguarda o rollout concluir |

## Testes

```bash
pip install -r app/requirements-dev.txt
pytest app/tests/ -v
```

O pipeline de CI roda os testes automaticamente em todo push. A imagem de producao nao inclui dependencias de teste.

## Observabilidade

O Grafana inclui o dashboard **Demo App SRE Overview** com tres paineis:

- **Request rate** — volume de requisicoes por status HTTP
- **P95 latency** — percentil 95 da duracao das requisicoes
- **Error rate (5xx)** — proporcao de erros com threshold visual (verde / amarelo / vermelho)

Acesso:

```bash
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
# http://localhost:3000  (admin / admin)
```

## Comandos Uteis

```bash
kubectl get pods -A
kubectl get applications -n argocd
helm template demo helm/demo-app
kubectl port-forward -n argocd svc/argocd-server 8080:80
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
# Ou abrir todos de uma vez:
./scripts/port-forward.sh
```

Credenciais padrao do Grafana neste lab:

```txt
admin / admin
```
