include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

dependencies {
  paths = ["../../cluster", "../arc-controller"]
}

terraform {
  source = "../../../terraform/modules/helm-release"
}

inputs = {
  kubernetes_context = include.root.locals.kubernetes_context

  release_name  = "devops-lab-runners"
  namespace     = "arc-runners"
  chart         = "gha-runner-scale-set"
  chart_version = "0.15.1"
  repository    = "oci://ghcr.io/actions/actions-runner-controller-charts"

  values_files = [
    "${get_repo_root()}/github-actions/arc-runners/values.yaml"
  ]
}