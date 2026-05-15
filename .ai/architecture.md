# Architecture

## Delivery Flow

```txt
GitLab.com
  -> GitLab Runner local
  -> Docker build
  -> Harbor HTTP registry
  -> Helm values update
  -> Argo CD sync
  -> kind cluster
  -> demo application
  -> Prometheus, Loki, Grafana
```

## Runtime Flow

```txt
Browser/curl
  -> NGINX Ingress Controller
  -> Kubernetes Service
  -> demo-app Pods
  -> JSON logs and Prometheus metrics
  -> Alloy, Loki and Prometheus
  -> Grafana dashboards
```

## Local Registry

`localhost:8088` is configured as an insecure HTTP registry for local use only.
`harbor.local:8088` can also be used when the hostname is present in the local hosts file.
Production registries must use TLS and trusted certificates.
