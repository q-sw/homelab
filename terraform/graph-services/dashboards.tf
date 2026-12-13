locals {
  services_dir = "${path.module}/services"

  platform_data = jsondecode(file("${local.services_dir}/platform.json"))

  # Add "service" join key to platform nodes so joinByField matches Prometheus without touching edges
  platform_graph_data = {
    nodes = [
      for n in local.platform_data.nodes : merge(n, {
        service = n.id
      })
    ]
    edges = local.platform_data.edges
  }

  # PromQL fallback giving grey / N/A to any service without Prometheus probes
  services_fallback_expr = join(" or ", [
    for n in local.platform_data.nodes :
    "label_replace(label_replace(label_replace(vector(0),\"color\",\"grey\",\"\",\"\"),\"secondaryStat\",\"N/A\",\"\",\"\"),\"service\",\"${n.id}\",\"\",\"\")"
  ])
  services_promql = "service:node_status or on(service) (${local.services_fallback_expr})"

  component_files = fileset("${local.services_dir}/components", "*.json")
  components_data = {
    details = {
      for f in local.component_files :
      trimsuffix(f, ".json") => jsondecode(file("${local.services_dir}/components/${f}"))
    }
  }

  # Strip probe/dashboard_uid config and add "component" join key + dynamic detailUrl
  components_graph_data = {
    details = {
      for svc_name, svc in local.components_data.details : svc_name => {
        nodes = [
          for n in svc.nodes : merge(
            { for k, v in n : k => v if k != "probe" && k != "dashboard_uid" },
            {
              component = n.id
              detailUrl = try(n.dashboard_uid, null) != null ? "/d/${n.dashboard_uid}/${n.dashboard_uid}?var-service=${svc_name}&var-component=${n.id}" : "/d/${var.composant_detail_dashboard_uid}/composant-detail?var-service=${svc_name}&var-component=${n.id}"
            }
          )
        ]
        edges = svc.edges
      }
    }
  }

  # PromQL fallback giving grey / NaN (N/A) to any component without Prometheus probes, filtered to $service
  components_fallback_expr = join(" or ", flatten([
    for svc_name, svc in local.components_data.details : [
      for n in svc.nodes :
      "label_replace(label_replace(label_replace(vector(0/0),\"color\",\"grey\",\"\",\"\"),\"service\",\"${svc_name}\",\"\",\"\"),\"component\",\"${n.id}\",\"\",\"\")"
    ]
  ]))
  composants_promql = "component:node_status{service=\"$service\"} or on(service,component) ((${local.components_fallback_expr}) and on(service) label_replace(vector(1),\"service\",\"$service\",\"\",\"\"))"
}

resource "grafana_apps_dashboard_dashboard_v2beta1" "services" {
  metadata {
    uid        = var.services_dashboard_uid
    folder_uid = grafana_folder.services.uid
  }

  options {
    overwrite = true
  }

  spec {
    title = "Services"
    tags  = ["services", "topology"]
    json = templatefile("${path.module}/templates/services.json.tftpl", {
      datasource_uid            = grafana_data_source.infinity.uid
      prometheus_datasource_uid = var.prometheus_datasource_uid
      composants_dashboard_uid  = var.composants_dashboard_uid
      data_json                 = jsonencode(jsonencode(local.platform_graph_data))
      promql_expr               = jsonencode(local.services_promql)
    })
  }
}

resource "grafana_apps_dashboard_dashboard_v2beta1" "composants" {
  metadata {
    uid        = var.composants_dashboard_uid
    folder_uid = grafana_folder.services.uid
  }

  options {
    overwrite = true
  }

  spec {
    title = "Composants"
    tags  = ["services", "components", "topology"]
    json = templatefile("${path.module}/templates/composants.json.tftpl", {
      datasource_uid                 = grafana_data_source.infinity.uid
      prometheus_datasource_uid      = var.prometheus_datasource_uid
      services_dashboard_uid         = var.services_dashboard_uid
      composant_detail_dashboard_uid = var.composant_detail_dashboard_uid
      data_json                      = jsonencode(jsonencode(local.components_graph_data))
      promql_expr                    = jsonencode(local.composants_promql)
    })
  }
}

resource "grafana_dashboard" "composant_detail" {
  folder    = grafana_folder.services.uid
  overwrite = true

  config_json = templatefile("${path.module}/templates/composant-detail.json.tftpl", {
    dashboard_uid             = var.composant_detail_dashboard_uid
    prometheus_datasource_uid = var.prometheus_datasource_uid
    services_dashboard_uid    = var.services_dashboard_uid
    composants_dashboard_uid  = var.composants_dashboard_uid
  })
}

locals {
  golden_signal_dashboards = {
    "gs-cilium"       = "templates/gs-cilium.json.tftpl"
    "gs-flux"         = "templates/gs-flux.json.tftpl"
    "gs-kubernetes"   = "templates/gs-kubernetes.json.tftpl"
    "gs-kyverno"      = "templates/gs-kyverno.json.tftpl"
    "gs-cert-manager" = "templates/gs-cert-manager.json.tftpl"
    "gs-vault"        = "templates/gs-vault.json.tftpl"
    "gs-loki"         = "templates/gs-loki.json.tftpl"
    "gs-prometheus"   = "templates/gs-prometheus.json.tftpl"
    "gs-gitea"        = "templates/gs-gitea.json.tftpl"
  }
}

resource "grafana_dashboard" "golden_signals" {
  for_each  = local.golden_signal_dashboards
  folder    = grafana_folder.services.uid
  overwrite = true

  config_json = templatefile("${path.module}/${each.value}", {
    prometheus_datasource_uid = var.prometheus_datasource_uid
    services_dashboard_uid    = var.services_dashboard_uid
    composants_dashboard_uid  = var.composants_dashboard_uid
  })
}
