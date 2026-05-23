#!/usr/bin/env bash
set -euo pipefail

kubectl get nodes
kubectl -n argocd get pods
kubectl -n dev get deploy,svc,ingress,pods
kubectl -n prod get deploy,svc,ingress,pods

printf '\nHTTP check:\n'
curl -I http://localhost/

printf '\nDev ingress check:\n'
curl -I -H 'Host: dev.solar.local' http://localhost/
