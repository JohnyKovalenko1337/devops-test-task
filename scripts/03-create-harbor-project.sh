#!/usr/bin/env bash
set -euo pipefail

HARBOR_URL="${HARBOR_URL:-https://harbor.local:8443}"
HARBOR_USER="${HARBOR_USER:-admin}"
HARBOR_PASSWORD="${HARBOR_PASSWORD:-Harbor12345}"
PROJECT_NAME="${PROJECT_NAME:-library}"

status="$(curl -k -sS -o /tmp/harbor-project-check.json -w '%{http_code}' \
  -u "${HARBOR_USER}:${HARBOR_PASSWORD}" \
  "${HARBOR_URL}/api/v2.0/projects/${PROJECT_NAME}")"

if [ "${status}" = "200" ]; then
  printf 'Harbor project %s already exists\n' "${PROJECT_NAME}"
  exit 0
fi

curl -k -sS -u "${HARBOR_USER}:${HARBOR_PASSWORD}" \
  -H 'Content-Type: application/json' \
  -X POST "${HARBOR_URL}/api/v2.0/projects" \
  -d "{\"project_name\":\"${PROJECT_NAME}\",\"metadata\":{\"public\":\"false\"},\"storage_limit\":-1}"

printf 'Created Harbor project %s\n' "${PROJECT_NAME}"

