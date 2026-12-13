# Prometheus (Observability)

* **Service** : `observability`
* **Dashboard Grafana** : `gs-prometheus` (`http://grafana.homelab.local/d/gs-prometheus/golden-signals-prometheus`)
* **Collecte** : `ServiceMonitor` natif `prometheus-kube-prometheus-prometheus`, Blackbox Probe HTTP sur
  `http://prometheus-kube-prometheus-prometheus.observability.svc.cluster.local:9090/-/healthy`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/-/healthy`) | Prometheus est le moteur central qui évalue toutes les règles Golden Signals et déclenche Alertmanager. |
| **Trafic** | `rate(prometheus_tsdb_head_samples_appended_total[5m])`, `prometheus_tsdb_head_series` | Mesure la charge d'ingestion (`remote_write` Alloy + scrapes directs) et la cardinalité active en mémoire. |
| **Erreurs** | `rate(prometheus_rule_evaluation_failures_total[5m])` | Un échec d'évaluation de règle (`PrometheusRule`) peut rendre les graphes de services ou les alertes aveugles. |
| **Latence** | `prometheus_engine_query_duration_histogram_seconds_bucket` (p95), `probe_duration_seconds` | Suit le temps d'exécution des requêtes PromQL qui alimentent Grafana et les recording rules. |
| **Saturation** | `container_memory_working_set_bytes` vs `kube_pod_container_resource_limits` | La TSDB Head consomme de la RAM proportionnellement aux séries actives ; anticiper la saturation évite un OOMKill. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe `/-/healthy`.
* **Orange (`WARN`)** : échec d'évaluation de règles (`prometheus_rule_evaluation_failures_total > 0`) ou latence probe
  > 500ms.
* **Vert (`OK`)** : endpoint healthy et aucune erreur d'évaluation de règles.
