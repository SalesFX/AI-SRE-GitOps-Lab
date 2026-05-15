# Troubleshooting

## Harbor Auth Failed

- Confirm Docker is logged in to `localhost:8088`.
- Confirm the project `demo` exists in Harbor.
- For the HTTP lab setup, confirm Docker Desktop allows `localhost:8088` as an insecure registry.

## Argo CD Sync Failed

- Check `kubectl get application -n argocd demo-app -o yaml`.
- Confirm `repoURL` points to the real GitLab repository.
- Confirm the Helm chart renders locally with `helm template demo helm/demo-app`.

## Ingress Webhook Timeout

- Wait for `ingress-nginx-controller-admission` endpoints.
- Reapply the ingress controller manifest if the admission job failed.
- For a local lab, avoid racing app deployment before ingress is ready.

## Prometheus Target Missing

- Confirm ServiceMonitor CRDs exist.
- Confirm `serviceMonitor.enabled=true`.
- Confirm kube-prometheus-stack uses `serviceMonitorSelectorNilUsesHelmValues=false`.
