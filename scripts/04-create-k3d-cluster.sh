#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="${CLUSTER_NAME:-solar-system}"

if k3d cluster list "${CLUSTER_NAME}" >/dev/null 2>&1; then
  printf 'k3d cluster %s already exists\n' "${CLUSTER_NAME}"
else
  k3d cluster create "${CLUSTER_NAME}" \
    --servers 1 \
    --agents 1 \
    --port "80:80@loadbalancer" \
    --port "443:443@loadbalancer"
fi

kubectl config use-context "k3d-${CLUSTER_NAME}"
kubectl get nodes
