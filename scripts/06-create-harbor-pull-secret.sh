#!/usr/bin/env bash
set -euo pipefail

HARBOR_HOST="${HARBOR_HOST:-harbor.local:8443}"
HARBOR_USER="${HARBOR_USER:-admin}"
HARBOR_PASSWORD="${HARBOR_PASSWORD:-Harbor12345}"

for namespace in dev prod; do
  kubectl create namespace "${namespace}" --dry-run=client -o yaml | kubectl apply -f -
  kubectl -n "${namespace}" create secret docker-registry harbor-registry \
    --docker-server="${HARBOR_HOST}" \
    --docker-username="${HARBOR_USER}" \
    --docker-password="${HARBOR_PASSWORD}" \
    --dry-run=client -o yaml | kubectl apply -f -
done

