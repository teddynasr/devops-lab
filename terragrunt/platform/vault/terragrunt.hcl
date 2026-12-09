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

  release_name  = "vault"
  namespace     = "vault"
  chart         = "vault"
  chart_version = "0.35.0"
  repository    = "https://helm.releases.hashicorp.com"

  values_files = [
    "${get_repo_root()}/hashicorp/vault/values.yaml"
  ]
}