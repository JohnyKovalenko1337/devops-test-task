#!/usr/bin/env bash
set -euo pipefail

HARBOR_USER="${HARBOR_USER:-admin}"
HARBOR_PASSWORD="${HARBOR_PASSWORD:-Harbor12345}"
HARBOR_HOSTNAME="${HARBOR_HOSTNAME:-harbor.local}"
ARGOCD_HARBOR_HOSTNAME="${ARGOCD_HARBOR_HOSTNAME:-host.k3d.internal}"
CLUSTER_NAME="${CLUSTER_NAME:-solar-system}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -f "${ROOT_DIR}/harbor/certs/ca.crt" ]; then
  kubectl -n argocd create configmap argocd-tls-certs-cm \
    --from-file="${HARBOR_HOSTNAME}=${ROOT_DIR}/harbor/certs/ca.crt" \
    --from-file="${ARGOCD_HARBOR_HOSTNAME}=${ROOT_DIR}/harbor/certs/ca.crt" \
    --dry-run=client -o yaml | kubectl apply -f -
fi

if docker ps --format '{{.Names}}' | grep -q "^k3d-${CLUSTER_NAME}-server-0$"; then
  HOST_IP="$(docker exec "k3d-${CLUSTER_NAME}-server-0" sh -c "awk '/host.k3d.internal/ {print \$1; exit}' /etc/hosts")"
  if [ -z "${HOST_IP}" ]; then
    HOST_IP="$(docker network inspect "k3d-${CLUSTER_NAME}" -f '{{(index .IPAM.Config 0).Gateway}}')"
  fi
  kubectl -n argocd patch deploy argocd-repo-server --type merge \
    -p "{\"spec\":{\"template\":{\"spec\":{\"hostAliases\":[{\"ip\":\"${HOST_IP}\",\"hostnames\":[\"${HARBOR_HOSTNAME}\",\"${ARGOCD_HARBOR_HOSTNAME}\"]}]}}}}"
fi

kubectl -n argocd rollout restart deploy/argocd-repo-server
kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=180s

kubectl -n argocd create secret generic harbor-oci-library \
  --from-literal=type=helm \
  --from-literal=name=harbor-library \
  --from-literal=url="${ARGOCD_HARBOR_HOSTNAME}:8443/library" \
  --from-literal=enableOCI=true \
  --from-literal=username="${HARBOR_USER}" \
  --from-literal=password="${HARBOR_PASSWORD}" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n argocd label secret harbor-oci-library \
  argocd.argoproj.io/secret-type=repository \
  --overwrite

kubectl apply -f argocd/projects.yaml
kubectl apply -f argocd/application-dev.yaml
kubectl apply -f argocd/application-prod.yaml
