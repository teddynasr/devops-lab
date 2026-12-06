#!/usr/bin/env bash
set -euo pipefail

helm upgrade --install online-boutique ./helm \
  --namespace staging \
  --create-namespace \
  -f ./helm/environments/staging/values.yaml