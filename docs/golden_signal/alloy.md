# Grafana Alloy (Observability)

* **Service** : `observability`
* **Dashboard Grafana** : `composant-detail` (`var-service=observability&var-component=alloy`)
* **Collecte** : `ServiceMonitor/alloy` (`:12345/metrics`), `kube-state-metrics` et `cAdvisor`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `kube_pod_status_ready{namespace="observability",pod=~"alloy-.*",condition="true"}` | Alloy est l'agent de collecte central (logs → Loki, `ServiceMonitor`/`PodMonitor` → Prometheus `remote_write`, traces OTLP → Tempo). S'il tombe, toute la télémétrie s'arrête. |
| **Trafic** | Métriques `alloy_*` et `prometheus_remote_storage_samples_total` | Confirme que les pipelines de collecte (métriques, logs, traces) tournent activement. |
| **Erreurs** | `prometheus_remote_storage_samples_failed_total`, échecs d'envoi Loki | Signale des pertes de métriques ou de logs entre le DaemonSet Alloy et les backends. |
| **Saturation** | `container_memory_working_set_bytes{pod=~"alloy-.*"}` | Les buffers `remote_write` et `loki.write` peuvent grossir rapidement si un backend ralentit. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : au moins un pod `alloy-*` non-Ready.
* **Vert (`OK`)** : tous les pods `alloy-*` Ready.
