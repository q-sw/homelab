variable "vault_address" {
  type        = string
  default     = "http://vault.vault.svc.cluster.local:8200"
  description = "Adresse du cluster Vault"
}

variable "root_token" {
  type        = string
  sensitive   = true
  description = "Jeton d'authentification Vault root/admin"
}
