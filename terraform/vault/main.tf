# 1. Activation du moteur de secrets KV v2
resource "vault_mount" "kvv2" {
  path        = "secret"
  type        = "kv-v2"
  description = "Homelab KV Secrets Engine v2"
}

# 2. Création d'une Politique de Sécurité Vault (Policy HCL)
resource "vault_policy" "myapp_policy" {
  name   = "myapp-policy"
  policy = <<EOT
path "secret/data/myapp/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}
EOT
}

# 3. Création d'un Secret KV de démonstration
resource "vault_kv_secret_v2" "myapp_config" {
  mount               = vault_mount.kvv2.path
  name                = "myapp/config"
  delete_all_versions = true
  data_json = jsonencode({
    environment = "homelab-dev"
    app_name    = "home-lab"
    status      = "active"
  })
}
