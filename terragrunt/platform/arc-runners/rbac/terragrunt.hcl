include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

dependencies {
  paths = ["../../../cluster"]
}

terraform {
  source = "${get_repo_root()}/terraform/modules/helm-release"
}

inputs = {
  kubernetes_context = include.root.locals.kubernetes_context

  release_name = "devops-lab-rbac"
  namespace    = "kube-system"
  chart        = "${get_repo_root()}/helm/rbac"

  values_files = [
    "${get_repo_root()}/helm/rbac/values.yaml"
  ]
}