include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "../../terraform/modules/kubernetes-namespaces"
}

inputs = {
  kubernetes_context = include.root.locals.kubernetes_context

  namespaces = [
    "dev",
    "staging",
    "prod",
    "vault",
    "external-secrets",
    "headlamp",
    "arc-systems",
    "arc-runners"
  ]
}
