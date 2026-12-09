locals {
  project_name       = "devops-lab"
  kubernetes_context = "k3d-devops-lab"
}

remote_state {
  backend = "local"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    path = "${get_repo_root()}/terragrunt/${path_relative_to_include()}/terraform.tfstate"
  }
}