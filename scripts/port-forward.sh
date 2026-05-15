#!/usr/bin/env bash
# Open all observability port-forwards in the background.
# Usage: ./scripts/port-forward.sh
# Stop all: kill $(cat /tmp/pf-pids.txt)
set -euo pipefail

PID_FILE=/tmp/pf-pids.txt
> "$PID_FILE"

start_pf() {
  local label=$1; shift
  kubectl port-forward "$@" &>/tmp/pf-"$label".log &
  echo $! >> "$PID_FILE"
  echo "[port-forward] $label → $* (pid $!)"
}

start_pf argocd      -n argocd     svc/argocd-server                        8080:80
start_pf grafana     -n monitoring svc/kube-prometheus-stack-grafana         3000:80
start_pf prometheus  -n monitoring svc/kube-prometheus-stack-prometheus      9090:9090
start_pf alertmanager -n monitoring svc/kube-prometheus-stack-alertmanager   9093:9093

echo ""
echo "All port-forwards started. PIDs in $PID_FILE"
echo "  Argo CD:      http://localhost:8080"
echo "  Grafana:      http://localhost:3000  (admin/admin)"
echo "  Prometheus:   http://localhost:9090"
echo "  AlertManager: http://localhost:9093"
echo ""
echo "Stop all: kill \$(cat $PID_FILE)"
