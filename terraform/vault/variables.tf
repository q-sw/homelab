variable "vault_address" {
  type        = string
  default     = "http://vault.vault.svc.cluster.local:8200"
  description = "Adresse du cluster Vault"
}

variable "vault_token" {
  type        = string
  default     = "root"
  sensitive   = true
  description = "Jeton d'authentification Vault root/admin"
}
