resource "grafana_data_source" "infinity" {
  type       = "yesoreyeram-infinity-datasource"
  name       = "Infinity"
  uid        = var.infinity_datasource_uid
  is_default = false

  json_data_encoded = jsonencode({
    global_queries = []
  })
}
