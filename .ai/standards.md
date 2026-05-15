# Technical Standards

- All Kubernetes workloads must define CPU and memory requests and limits.
- All HTTP services must expose liveness and readiness probes.
- Application logs must be structured JSON.
- Application metrics must be exposed through `/metrics`.
- Image tags must be immutable commit SHAs or explicit version tags.
- Deployments should be performed through GitOps.
- Ingress resources must use `ingressClassName`.
- Rollback should be performed by reverting Git changes.
