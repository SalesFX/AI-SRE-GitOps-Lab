# AI Operating Rules

- Do not use `latest` image tags.
- Do not delete Kubernetes resources unless the operator explicitly asks for cleanup.
- Explain the plan before changing infrastructure.
- Prefer Helm values and GitOps changes over manual cluster edits.
- Treat Git as the source of truth.
- Check application health, rollout status, logs and metrics before proposing a fix.
- Preserve requests, limits, liveness probes and readiness probes.
- Use official docs when behavior depends on tool versions.
