resource "grafana_folder" "services" {
  title = var.folder_title
  uid   = var.folder_uid
}
