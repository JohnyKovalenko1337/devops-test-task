#!/usr/bin/env bash
set -euo pipefail

required_bins=(docker helm kubectl openssl curl)
missing=()

for bin in "${required_bins[@]}"; do
  if ! command -v "${bin}" >/dev/null 2>&1; then
    missing+=("${bin}")
  fi
done

if ! command -v k3d >/dev/null 2>&1; then
  missing+=("k3d")
fi

if [ "${#missing[@]}" -gt 0 ]; then
  printf 'Missing required tools: %s\n' "${missing[*]}" >&2
  printf 'Install them first, then rerun this script.\n' >&2
  exit 1
fi

docker --version
docker compose version
helm version --short
kubectl version --client
k3d version
