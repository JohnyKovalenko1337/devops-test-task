#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HARBOR_HOST="${HARBOR_HOST:-harbor.local:8443}"
HARBOR_PROJECT="${HARBOR_PROJECT:-library}"
HARBOR_USER="${HARBOR_USER:-admin}"
HARBOR_PASSWORD="${HARBOR_PASSWORD:-Harbor12345}"
CA_FILE="${ROOT_DIR}/harbor/certs/ca.crt"

cd "${ROOT_DIR}"
helm lint charts/solar-system
helm package charts/solar-system
CHART_VERSION="$(helm show chart charts/solar-system | awk '/^version:/ {print $2}')"
helm registry login "${HARBOR_HOST}" \
  --ca-file "${CA_FILE}" \
  -u "${HARBOR_USER}" \
  -p "${HARBOR_PASSWORD}"
helm push "solar-system-${CHART_VERSION}.tgz" "oci://${HARBOR_HOST}/${HARBOR_PROJECT}" \
  --ca-file "${CA_FILE}"
