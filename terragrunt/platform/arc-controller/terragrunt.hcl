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

  release_name  = "arc-controller"
  namespace     = "arc-systems"
  chart         = "gha-runner-scale-set-controller"
  chart_version = "0.15.1"
  repository    = "oci://ghcr.io/actions/actions-runner-controller-charts"

  values_files = [
    "${get_repo_root()}/github-actions/arc-controller/values.yaml"
  ]
}