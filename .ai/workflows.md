# Workflows

## Deploy

1. Commit application changes.
2. GitLab CI builds and pushes an immutable image tag.
3. CI updates `helm/demo-app/values.yaml`.
4. Argo CD syncs the new desired state.
5. Validate rollout, logs and dashboard metrics.

## Rollback

1. Revert the commit that changed the image tag or Helm value.
2. Push to `main`.
3. Let Argo CD sync the previous desired state.
4. Confirm the rollout and error rate.

## Incident Response

1. Classify the symptom: availability, latency, error rate or deployment failure.
2. Inspect Argo CD health and sync status.
3. Inspect Kubernetes events.
4. Query logs in Loki.
5. Query metrics in Grafana/Prometheus.
6. Fix through Git and document the incident.
