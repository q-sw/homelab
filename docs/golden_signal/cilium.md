# Cilium (IaaS)

* **Service** : `iaas`
* **Dashboard Grafana** : `gs-cilium` (`http://grafana.homelab.local/d/gs-cilium/golden-signals-cilium`)
* **Collecte** : `PodMonitor/cilium-agent` (`:9962`, `:9965` Hubble), `PodMonitor/cilium-operator` (`:9963`), Blackbox
  Probe `http://hubble-ui.kube-system.svc.cluster.local:80/`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `kube_pod_status_ready{namespace="kube-system",pod=~"cilium-.*"}`, `probe_success` (Hubble UI) | Cilium est le CNI du cluster : un agent indisponible coupe la connectivité réseau sur tout le nœud. |
| **Trafic** | `rate(cilium_forward_count_total[5m])`, `rate(hubble_flows_processed_total[5m])`, `cilium_endpoint_state` | Permet de visualiser le volume de trafic réseau et le nombre d'endpoints gérés par eBPF. |
| **Erreurs** | `rate(cilium_drop_count_total[5m])` par raison (`Policy denied`, etc.) | Un pic de drops signale une régression de `NetworkPolicy`, un problème de routage ou du trafic bloqué anormalement. |
| **Latence** | `cilium_endpoint_regeneration_time_stats_seconds_bucket` (p95), `cilium_policy_implementation_delay_bucket` (p95) | Mesure la réactivité du dataplane lors de la création de pods ou de la mise à jour des politiques réseau. |
| **Saturation** | `cilium_bpf_map_pressure`, `container_cpu_usage_seconds_total` | Une map BPF saturée empêche la création de nouvelles connexions ou routes (pannes silencieuses critiques). |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : pod `cilium-*` non-Ready, probe Hubble UI KO, ou `cilium_bpf_map_pressure > 90 %`.
* **Orange (`WARN`)** : drops `Policy denied > 10 pps`, `cilium_bpf_map_pressure > 75 %`, ou latence probe > 500ms.
* **Vert (`OK`)** : tous les agents Ready, maps BPF < 75 %, drops normaux.
