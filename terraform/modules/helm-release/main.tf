provider "helm" {
  kubernetes = {
    config_path    = pathexpand("~/.kube/config")
    config_context = var.kubernetes_context
  }
}

resource "helm_release" "this" {
  name      = var.release_name
  namespace = var.namespace

  chart      = var.chart
  version    = var.chart_version
  repository = var.repository

  values = [
    for values_file in var.values_files :
    file(values_file)
  ]

  create_namespace = false
  wait             = true
  timeout          = 300
}