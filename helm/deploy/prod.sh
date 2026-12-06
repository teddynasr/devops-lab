#!/usr/bin/env bash
set -euo pipefail

helm upgrade --install online-boutique ./helm \
  --namespace prod \
  --create-namespace \
  -f ./helm/environments/prod/values.yaml