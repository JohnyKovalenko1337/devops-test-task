#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLUSTER_NAME="${CLUSTER_NAME:-solar-system}"
HARBOR_HOSTNAME="${HARBOR_HOSTNAME:-harbor.local}"
CERT_FILE="${ROOT_DIR}/harbor/certs/ca.crt"
NETWORK_NAME="k3d-${CLUSTER_NAME}"

if [ ! -f "${CERT_FILE}" ]; then
  printf 'Missing CA certificate: %s\n' "${CERT_FILE}" >&2
  printf 'Run scripts/01-generate-harbor-certs.sh first.\n' >&2
  exit 1
fi

NODE_NAMES="$(docker ps --format '{{.Names}}' | grep -E "^k3d-${CLUSTER_NAME}-(server|agent)-[0-9]+$" || true)"

if [ -z "${NODE_NAMES}" ]; then
  printf 'No k3d nodes found for cluster %s\n' "${CLUSTER_NAME}" >&2
  exit 1
fi

FIRST_NODE="$(printf '%s\n' ${NODE_NAMES} | head -n 1)"
HOST_IP="$(docker exec "${FIRST_NODE}" sh -c "awk '/host.k3d.internal/ {print \$1; exit}' /etc/hosts")"
if [ -z "${HOST_IP}" ]; then
  HOST_IP="$(docker network inspect "${NETWORK_NAME}" -f '{{(index .IPAM.Config 0).Gateway}}')"
fi

for node in ${NODE_NAMES}; do
  docker exec "${node}" mkdir -p /usr/local/share/ca-certificates
  docker cp "${CERT_FILE}" "${node}:/usr/local/share/ca-certificates/${HARBOR_HOSTNAME}.crt"
  docker exec "${node}" sh -c "update-ca-certificates >/dev/null 2>&1 || true"
  docker exec "${node}" sh -c "awk '!(/[[:space:]]${HARBOR_HOSTNAME}\$/)' /etc/hosts > /tmp/hosts && cat /tmp/hosts > /etc/hosts && echo '${HOST_IP} ${HARBOR_HOSTNAME}' >> /etc/hosts"
  docker exec "${node}" mkdir -p "/var/lib/rancher/k3s/agent/etc/containerd/certs.d/${HARBOR_HOSTNAME}:8443"
  docker cp "${CERT_FILE}" "${node}:/var/lib/rancher/k3s/agent/etc/containerd/certs.d/${HARBOR_HOSTNAME}:8443/ca.crt"
  docker exec "${node}" sh -c "cat > '/var/lib/rancher/k3s/agent/etc/containerd/certs.d/${HARBOR_HOSTNAME}:8443/hosts.toml' <<EOF
server = \"https://${HARBOR_HOSTNAME}:8443\"

[host.\"https://${HARBOR_HOSTNAME}:8443\"]
  capabilities = [\"pull\", \"resolve\", \"push\"]
  ca = \"/var/lib/rancher/k3s/agent/etc/containerd/certs.d/${HARBOR_HOSTNAME}:8443/ca.crt\"
EOF"
done

printf 'Trusted %s CA and host mapping on k3d nodes.\n' "${HARBOR_HOSTNAME}"
printf 'Host IP used inside k3d network: %s\n' "${HOST_IP}"
