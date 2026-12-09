include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

dependencies {
  paths = [
    "../../cluster",
    "../external-secrets"
  ]
}

terraform {
  source = "../../../terraform/modules/kubernetes-manifests"
}

inputs = {
  kubernetes_context = include.root.locals.kubernetes_context

  manifest_files = {
    secret-store = "${get_repo_root()}/hashicorp/external-secrets/prod-secret-store.yaml"

    external-secret = "${get_repo_root()}/hashicorp/external-secrets/prod-postgres.yaml"
  }
}