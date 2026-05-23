#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CERT_DIR="${ROOT_DIR}/harbor/certs"
HOSTNAME="${HARBOR_HOSTNAME:-harbor.local}"

mkdir -p "${CERT_DIR}"

cat > "${CERT_DIR}/ca.conf" <<EOF
[req]
distinguished_name = dn
x509_extensions = v3_ca
prompt = no

[dn]
CN = ${HOSTNAME} Local CA

[v3_ca]
basicConstraints = critical, CA:TRUE, pathlen:1
keyUsage = critical, keyCertSign, cRLSign
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer
EOF

cat > "${CERT_DIR}/${HOSTNAME}.conf" <<EOF
[req]
distinguished_name = dn
req_extensions = v3_req
prompt = no

[dn]
CN = ${HOSTNAME}

[v3_req]
basicConstraints = critical, CA:FALSE
keyUsage = critical, digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = @alt_names

[alt_names]
DNS.1 = ${HOSTNAME}
DNS.2 = host.k3d.internal
IP.1 = 127.0.0.1
EOF

openssl genrsa -out "${CERT_DIR}/ca.key" 4096
openssl req -x509 -new -nodes -sha512 -days 3650 \
  -key "${CERT_DIR}/ca.key" \
  -config "${CERT_DIR}/ca.conf" \
  -out "${CERT_DIR}/ca.crt"

openssl genrsa -out "${CERT_DIR}/${HOSTNAME}.key" 4096
openssl req -sha512 -new \
  -key "${CERT_DIR}/${HOSTNAME}.key" \
  -config "${CERT_DIR}/${HOSTNAME}.conf" \
  -out "${CERT_DIR}/${HOSTNAME}.csr"

openssl x509 -req -sha512 -days 3650 \
  -extfile "${CERT_DIR}/${HOSTNAME}.conf" \
  -extensions v3_req \
  -CA "${CERT_DIR}/ca.crt" \
  -CAkey "${CERT_DIR}/ca.key" \
  -set_serial 1001 \
  -in "${CERT_DIR}/${HOSTNAME}.csr" \
  -out "${CERT_DIR}/${HOSTNAME}.crt"

printf 'Generated Harbor certificates in %s\n' "${CERT_DIR}"
printf 'Add this host entry if it is missing: 127.0.0.1 %s\n' "${HOSTNAME}"
