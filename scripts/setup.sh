#!/usr/bin/env bash
# Full local lab bootstrap: cluster → ingress → argocd → monitoring → registry → app
set -euo pipefail

log() { echo "[setup] $*"; }

log "Starting harbor registry..."
make harbor

log "Creating kind cluster..."
make cluster

log "Installing NGINX ingress controller..."
make ingress

log "Installing Argo CD..."
make argocd

log "Installing monitoring stack (Prometheus, Loki, Alloy, Grafana)..."
make monitoring

log "Applying Argo CD application manifest..."
kubectl apply -f argocd/application.yaml

log ""
log "Setup complete. Next steps:"
log "  1. Add to C:\\Windows\\System32\\drivers\\etc\\hosts:"
log "       127.0.0.1 demo.local"
log "  2. Access Argo CD:  kubectl port-forward -n argocd svc/argocd-server 8080:80"
log "  3. Access Grafana:  kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80"
log "  4. Push code to GitLab main branch to trigger the CI/CD pipeline."
