provider "grafana" {
  url  = var.grafana_url
  auth = var.grafana_auth != "" ? var.grafana_auth : "${var.admin-user}:${var.admin-password}"
}

provider "kubernetes" {}
