variable "kubernetes_context" {
  description = "Kubernetes context to connect to"
  type        = string
}

variable "namespaces" {
  description = "Namespaces managed by Terraform"
  type        = set(string)
}