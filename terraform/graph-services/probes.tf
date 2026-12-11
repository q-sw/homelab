locals {
  prometheus_probes = merge([
    for service_name, svc in local.components_data.details : {
      for node in svc.nodes :
      "${service_name}-${node.id}" => {
        service   = service_name
        component = node.id
        target    = node.probe.target
        module    = try(node.probe.module, "http_2xx")
      }
      if try(node.probe.target, null) != null
    }
  ]...)
}

resource "kubernetes_manifest" "probe" {
  for_each = local.prometheus_probes

  manifest = {
    apiVersion = "monitoring.coreos.com/v1"
    kind       = "Probe"
    metadata = {
      name      = "graph-services-${each.key}"
      namespace = var.probes_namespace
      labels = {
        release = "prometheus"
        app     = "graph-services"
      }
    }
    spec = {
      interval = "30s"
      module   = each.value.module
      prober = {
        url = var.blackbox_exporter_url
      }
      targets = {
        staticConfig = {
          static = [each.value.target]
          labels = {
            service   = each.value.service
            component = each.value.component
          }
        }
      }
    }
  }
}
