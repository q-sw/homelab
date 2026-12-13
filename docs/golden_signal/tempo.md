# Tempo (Observability)

* **Service** : `observability`
* **Dashboard Grafana** : `composant-detail` (`var-service=observability&var-component=tempo`)
* **Collecte** : `ServiceMonitor/tempo` (`:3200/metrics`), Blackbox Probe HTTP sur
  `http://tempo.observability.svc.cluster.local:3200/ready`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/ready` sur `tempo:3200`) | Garantit que le backend de traces OpenTelemetry est prêt à recevoir les spans transmis par Alloy. |
| **Trafic** | Métriques `tempo_distributor_spans_received_total` / `tempo_request_duration_seconds_count` | Suit le volume de traces distribuées ingérées et interrogées. |
| **Erreurs** | `probe_success == 0`, erreurs HTTP sur `/ready` ou ingestion | Alerte en cas de perte de capacité d'ingestion des traces. |
| **Latence** | `probe_duration_seconds`, latence des requêtes TraceQL | Mesure la réactivité du stockage de traces. |
| **Saturation** | `container_memory_working_set_bytes{pod=~"tempo.*"}` | Surveille la RAM de Tempo lors des pics de traces. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe `/ready`.
* **Orange (`WARN`)** : latence probe > **500ms**.
* **Vert (`OK`)** : `/ready` HTTP 200 en moins de 500ms.
