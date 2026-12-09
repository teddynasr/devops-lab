variable "kubernetes_context" {
  description = "Kubernetes context to connect to"
  type        = string
}

variable "manifest_files" {
  description = "Map of manifest identifiers to YAML file paths"
  type        = map(string)
}