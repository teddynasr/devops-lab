#!/usr/bin/env bash
set -euo pipefail

helm upgrade --install online-boutique ./helm \
  --namespace dev \
  --create-namespace \
  -f ./helm/environments/dev/values.yaml