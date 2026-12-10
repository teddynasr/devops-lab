include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

dependencies {
  paths = ["../../cluster"]
}

terraform {
  source = "../../../terraform/modules/helm-release"
}

inputs = {
  kubernetes_context = include.root.locals.kubernetes_context

  release_name  = "external-secrets"
  namespace     = "external-secrets"
  chart         = "external-secrets"
  chart_version = "2.15.0"
  repository    = "https://charts.external-secrets.io"

  values_files = ["${get_repo_root()}/hashicorp/external-secrets/values.yaml"]
}
