#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HARBOR_HOSTNAME="${HARBOR_HOSTNAME:-harbor.local}"
HARBOR_HTTPS_PORT="${HARBOR_HTTPS_PORT:-8443}"
HARBOR_ADMIN_PASSWORD="${HARBOR_ADMIN_PASSWORD:-Harbor12345}"
CERT_DIR="${ROOT_DIR}/harbor/certs"
DATA_VOLUME="${HARBOR_DATA_VOLUME:-${ROOT_DIR}/harbor/data}"

cat > "${ROOT_DIR}/harbor/harbor.yml" <<EOF
hostname: ${HARBOR_HOSTNAME}

http:
  port: 8080

https:
  port: ${HARBOR_HTTPS_PORT}
  certificate: ${CERT_DIR}/${HARBOR_HOSTNAME}.crt
  private_key: ${CERT_DIR}/${HARBOR_HOSTNAME}.key

harbor_admin_password: ${HARBOR_ADMIN_PASSWORD}

database:
  password: root123
  max_idle_conns: 100
  max_open_conns: 900
  conn_max_lifetime: 5m
  conn_max_idle_time: 0

data_volume: ${DATA_VOLUME}

trivy:
  ignore_unfixed: false
  skip_update: false
  skip_java_db_update: false
  offline_scan: false
  security_check: vuln
  insecure: false
  timeout: 5m0s

jobservice:
  max_job_workers: 10
  max_job_duration_hours: 24
  job_loggers:
    - STD_OUTPUT
    - FILE
  logger_sweeper_duration: 1

notification:
  webhook_job_max_retry: 3
  webhook_job_http_client_timeout: 3

log:
  level: info
  local:
    rotate_count: 50
    rotate_size: 200M
    location: /var/log/harbor

proxy:
  http_proxy:
  https_proxy:
  no_proxy:
  components:
    - core
    - jobservice
    - trivy

_version: 2.14.0
EOF

printf 'Rendered %s\n' "${ROOT_DIR}/harbor/harbor.yml"
printf 'Copy this file into the extracted Harbor installer directory before running ./install.sh\n'
