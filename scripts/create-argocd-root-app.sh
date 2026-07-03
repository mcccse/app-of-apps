#!/usr/bin/env bash
set -euo pipefail

# Konfig (kan överskridas via miljövariabler)
ARGOCD_NAMESPACE="${ARGOCD_NAMESPACE:-argocd}"
GITEA_NAMESPACE="${GITEA_NAMESPACE:-gitea}"
GITEA_SECRET="${GITEA_SECRET:-gitea-admin}"
GITEA_SVC="${GITEA_SVC:-gitea-http.gitea.svc.cluster.local:3000}"
APPS_REPO_NAME="${APPS_REPO_NAME:-app-of-apps}"
REPO_SECRET_NAME="${REPO_SECRET_NAME:-gitea-app-of-apps-repo}"
APPS_PATH="${APPS_PATH:-clusters/dev-nbg}"

# Hämta Gitea admin-credentials från klustret
ADMIN_USER="$(kubectl -n "${GITEA_NAMESPACE}" get secret "${GITEA_SECRET}" -o jsonpath='{.data.username}' | base64 -d)"
ADMIN_PASS="$(kubectl -n "${GITEA_NAMESPACE}" get secret "${GITEA_SECRET}" -o jsonpath='{.data.password}' | base64 -d)"

# Bygg repo-URL
REPO_URL="http://${GITEA_SVC}/${ADMIN_USER}/${APPS_REPO_NAME}.git"

# Skapa/uppdatera Argo CD repository-secret
kubectl -n "${ARGOCD_NAMESPACE}" apply -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: ${REPO_SECRET_NAME}
  labels:
    argocd.argoproj.io/secret-type: repository
type: Opaque
stringData:
  url: ${REPO_URL}
  username: ${ADMIN_USER}
  password: ${ADMIN_PASS}
EOF

echo "Skapade/uppdaterade repo-secret '${REPO_SECRET_NAME}' i namespace '${ARGOCD_NAMESPACE}'."

# Applicera root App of Apps
kubectl apply -f - <<EOF
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: app-of-apps
  namespace: ${ARGOCD_NAMESPACE}
spec:
  project: default
  source:
    repoURL: ${REPO_URL}
    targetRevision: HEAD
    path: ${APPS_PATH}
  destination:
    server: https://kubernetes.default.svc
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
EOF
