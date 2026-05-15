# Argo CD

Argo CD keeps the cluster synchronized with Git.

Update `argocd/application.yaml` before applying it:

Current repo:

```yaml
repoURL: https://gitlab.com/notsamuelsales/ai-sre-gitops-lab.git
```

Apply:

```bash
kubectl apply -n argocd -f argocd/application.yaml
```

Operational rule: application changes should be made through Git and Helm values, not manual `kubectl apply` against workload manifests.

Install Argo CD itself with server-side apply because current CRDs are large:

```bash
kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
```

For local port-forward access over HTTP:

```bash
kubectl patch configmap argocd-cmd-params-cm -n argocd --type merge --patch-file argocd/local-insecure-cmd-params-patch.yaml
kubectl rollout restart deployment/argocd-server -n argocd
kubectl port-forward -n argocd svc/argocd-server 8080:80
```
