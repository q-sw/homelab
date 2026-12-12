output "services_dashboard_uid" {
  description = "UID of the Services dashboard in Grafana."
  value       = var.services_dashboard_uid
}

output "composants_dashboard_uid" {
  description = "UID of the Composants dashboard in Grafana."
  value       = var.composants_dashboard_uid
}

output "composant_detail_dashboard_uid" {
  description = "UID of the per-component diagnostic detail dashboard in Grafana."
  value       = var.composant_detail_dashboard_uid
}

output "loaded_services" {
  description = "List of services loaded from services/components/*.json."
  value       = sort(keys(local.components_data.details))
}

output "probes_count" {
  description = "Number of Blackbox Probe CRDs managed in Kubernetes."
  value       = length(local.prometheus_probes)
}
