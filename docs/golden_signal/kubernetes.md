# Kubernetes (IaaS)

* **Service** : `iaas`
* **Dashboard Grafana** : `gs-kubernetes` (`http://grafana.homelab.local/d/gs-kubernetes/golden-signals-kubernetes`)
* **Collecte** : `ServiceMonitor` natifs `kube-prometheus-stack` (`apiserver`, `kube-state-metrics`, `node-exporter`,
  `kubelet` / `cAdvisor`).

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `kube_node_status_condition{condition="Ready",status="true"}` | Un nœud non-Ready impacte immédiatement l'ordonnancement et la disponibilité des workloads du cluster. |
| **Trafic** | `rate(apiserver_request_total[5m])` par verbe | Mesure la charge du plan de contrôle (boucles de réconciliation, controllers, utilisateurs). |
| **Erreurs** | `kube_pod_container_status_waiting_reason{reason="CrashLoopBackOff"}`, `apiserver_request_total{code=~"5.."}`, `kube_pod_container_status_restarts_total` | Détecte les pods instables et les erreurs internes de l'API Server avant qu'elles ne bloquent les déploiements. |
| **Latence** | `apiserver_request_duration_seconds_bucket` (p95 hors `WATCH`) | Une latence élevée sur l'API Server ralentit FluxCD, Kyverno, Cilium et tous les opérateurs. |
| **Saturation** | `node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes`, `node_cpu_seconds_total` | Prévient les évictions de pods et les `OOMKilled` à l'échelle des nœuds. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : au moins un nœud Kubernetes en état `Ready=false`.
* **Orange (`WARN`)** : au moins un conteneur en `CrashLoopBackOff`, ou mémoire nœud > **90 %**.
* **Vert (`OK`)** : tous les nœuds Ready, aucun `CrashLoopBackOff`, mémoire nœuds ≤ 90 %.
