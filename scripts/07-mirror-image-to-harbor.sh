#!/usr/bin/env bash
set -euo pipefail

SOURCE_IMAGE="${SOURCE_IMAGE:-siddharth67/solar-system:v9}"
TARGET_IMAGE="${TARGET_IMAGE:-harbor.local:8443/library/solar-system:v9}"
HARBOR_HOST="${HARBOR_HOST:-harbor.local:8443}"
HARBOR_USER="${HARBOR_USER:-admin}"
HARBOR_PASSWORD="${HARBOR_PASSWORD:-Harbor12345}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCKER_CERT_DIR="${HOME}/.docker/certs.d/${HARBOR_HOST}"

if [ -f "${ROOT_DIR}/harbor/certs/ca.crt" ]; then
  mkdir -p "${DOCKER_CERT_DIR}"
  cp "${ROOT_DIR}/harbor/certs/ca.crt" "${DOCKER_CERT_DIR}/ca.crt"
fi

docker login "${HARBOR_HOST}" -u "${HARBOR_USER}" -p "${HARBOR_PASSWORD}"
docker pull "${SOURCE_IMAGE}"
docker tag "${SOURCE_IMAGE}" "${TARGET_IMAGE}"
docker push "${TARGET_IMAGE}"

printf 'Mirrored %s to %s\n' "${SOURCE_IMAGE}" "${TARGET_IMAGE}"
