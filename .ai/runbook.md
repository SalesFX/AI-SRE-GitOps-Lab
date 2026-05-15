# Runbook

## CrashLoopBackOff

1. Check pod status: `kubectl get pods -n demo`.
2. Inspect events: `kubectl describe pod -n demo <pod>`.
3. Read logs: `kubectl logs -n demo <pod> --previous`.
4. Check recent Git changes to Helm values or app code.
5. Roll back by reverting the Git commit that introduced the failure.

## ImagePullBackOff

1. Confirm image name and tag in `helm/demo-app/values.yaml`.
2. Confirm the image exists in `localhost:8088/demo/demo-app`.
3. Check Docker/kind insecure registry configuration.
4. Check pull secret if Harbor authentication is enabled.

## Ingress Broken

1. Confirm `/etc/hosts` or Windows hosts contains `127.0.0.1 demo.local`.
2. Check ingress controller pods in `ingress-nginx`.
3. Describe the Ingress in namespace `demo`.
4. Validate service endpoints.

## High Latency

1. Trigger `/slow` to reproduce.
2. Check Grafana p95 latency panel.
3. Query logs in Loki for slow request duration.
4. Check CPU and memory usage before scaling or changing limits.
