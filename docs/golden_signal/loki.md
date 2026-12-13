# Loki (Observability)

* **Service** : `observability`
* **Dashboard Grafana** : `gs-loki` (`http://grafana.homelab.local/d/gs-loki/golden-signals-loki`)
* **Collecte** : `ServiceMonitor/loki` (`:3100/metrics`), Blackbox Probe HTTP sur
  `http://loki.observability.svc.cluster.local:3100/ready`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/ready` sur `loki:3100`) | Vérifie que l'instance Loki est prête à recevoir les logs poussés par Alloy et à répondre aux requêtes LogQL. |
| **Trafic** | `rate(loki_distributor_lines_received_total[5m])`, `rate(loki_distributor_bytes_received_total[5m])` | Mesure le débit d'ingestion de logs (détecte un pod trop verbeux ou un arrêt de collecte Alloy). |
| **Erreurs** | `rate(loki_request_duration_seconds_count{status_code=~"4..\|5.."}[5m])` | Identifie les rejets d'ingestion (limites de débit, timestamps hors ordre) et les erreurs internes de requête. |
| **Latence** | `loki_request_duration_seconds_bucket` (p95 par route Push / Query) | Suit le temps de réponse des écritures et des recherches LogQL dans Grafana. |
| **Saturation** | `container_memory_working_set_bytes{pod=~"loki.*"}`, métriques `loki_compactor_*` | Contrôle la RAM des composants Loki (ingester/querier/caches) et la bonne exécution de la rétention. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe `http://loki.observability.svc.cluster.local:3100/ready`.
* **Orange (`WARN`)** : erreurs 5xx Loki > **0.5 req/s** sur 5 minutes, ou latence probe > 500ms.
* **Vert (`OK`)** : Loki prêt, ingestion saine et taux d'erreurs 5xx sous le seuil.
