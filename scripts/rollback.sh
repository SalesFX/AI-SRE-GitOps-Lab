#!/usr/bin/env bash
# Rollback demo-app to a previous commit via GitOps (git revert + push).
# Usage: ./scripts/rollback.sh [<commit-sha>]
#   No argument: reverts HEAD (last commit).
#   With SHA:    reverts the specified commit.
set -euo pipefail

TARGET="${1:-HEAD}"

echo "[rollback] Current git log (last 5):"
git log --oneline -5
echo ""

if [[ "$TARGET" == "HEAD" ]]; then
  echo "[rollback] Reverting HEAD..."
  git revert --no-edit HEAD
else
  echo "[rollback] Reverting commit $TARGET..."
  git revert --no-edit "$TARGET"
fi

echo ""
echo "[rollback] Pushing to main — Argo CD will sync automatically..."
git push origin main

echo ""
echo "[rollback] Waiting for rollout..."
kubectl rollout status deployment/demo -n demo --timeout=120s

echo ""
echo "[rollback] Pod status after rollback:"
kubectl get pods -n demo

echo ""
echo "[rollback] Done. Verify in Grafana that error rate has returned to baseline."
