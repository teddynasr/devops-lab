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

  release_name  = "online-boutique"
  namespace     = "staging"
  chart         = "${get_repo_root()}/helm"
  chart_version = "0.1.0"

  values_files = [
    "${get_repo_root()}/helm/environments/staging/values.yaml"
  ]
}