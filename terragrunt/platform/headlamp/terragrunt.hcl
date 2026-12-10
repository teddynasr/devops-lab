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

  release_name  = "headlamp"
  namespace     = "headlamp"
  chart         = "headlamp"
  chart_version = "0.46.0"
  repository    = "https://kubernetes-sigs.github.io/headlamp/"

  values_files = ["${get_repo_root()}/headlamp/values.yaml"]
}