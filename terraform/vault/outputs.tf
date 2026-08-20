output "kv_mount_path" {
  value       = vault_mount.kvv2.path
  description = "Chemin de montage du moteur KV v2"
}

output "policy_name" {
  value       = vault_policy.myapp_policy.name
  description = "Nom de la politique Vault créée"
}

output "secret_path" {
  value       = vault_kv_secret_v2.myapp_config.name
  description = "Nom du secret KV créé"
}
