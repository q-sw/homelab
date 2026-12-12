variable "grafana_url" {
  description = "Base URL of the target Grafana instance."
  type        = string
  default     = "http://prometheus-grafana.observability.svc.cluster.local"
}

variable "grafana_auth" {
  description = "Grafana credentials ('username:password' or Service Account Token). Overrides admin-user/admin-password when set."
  type        = string
  default     = ""
  sensitive   = true
}

variable "admin-user" {
  description = "Grafana admin username (injected from prometheus-grafana Secret)."
  type        = string
  default     = "admin"
  sensitive   = true
}

variable "admin-password" {
  description = "Grafana admin password (injected from prometheus-grafana Secret)."
  type        = string
  default     = ""
  sensitive   = true
}

variable "folder_title" {
  description = "Title of the Grafana folder containing the service graph dashboards."
  type        = string
  default     = "Services"
}

variable "folder_uid" {
  description = "Stable UID of the Grafana folder."
  type        = string
  default     = "services"
}

variable "infinity_datasource_uid" {
  description = "Stable UID of the Infinity datasource."
  type        = string
  default     = "infinity"
}

variable "prometheus_datasource_uid" {
  description = "UID of the existing Prometheus datasource provisioned by kube-prometheus-stack."
  type        = string
  default     = "prometheus"
}

variable "services_dashboard_uid" {
  description = "Stable UID of the top-level Services dashboard."
  type        = string
  default     = "services"
}

variable "composants_dashboard_uid" {
  description = "Stable UID of the Composants drill-down dashboard."
  type        = string
  default     = "composants"
}

variable "composant_detail_dashboard_uid" {
  description = "Stable UID of the per-component diagnostic detail dashboard."
  type        = string
  default     = "composant-detail"
}

variable "blackbox_exporter_url" {
  description = "Blackbox Exporter host:port reachable from Prometheus."
  type        = string
  default     = "prometheus-blackbox-exporter.observability.svc.cluster.local:9115"
}

variable "probes_namespace" {
  description = "Kubernetes namespace where Prometheus Operator Probe CRDs are created."
  type        = string
  default     = "observability"
}
