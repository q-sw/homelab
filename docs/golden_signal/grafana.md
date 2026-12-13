# Grafana (Observability)

* **Service** : `observability`
* **Dashboard Grafana** : `composant-detail` (`var-service=observability&var-component=grafana`)
* **Collecte** : `ServiceMonitor/prometheus-grafana`, Blackbox Probe HTTP sur
  `http://prometheus-grafana.observability.svc.cluster.local/api/health`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/api/health`), `probe_http_status_code` | Vérifie que le serveur Grafana et sa base de données interne répondent (`"database": "ok"`). |
| **Trafic** | `rate(grafana_http_request_duration_seconds_count[5m])` | Suit l'utilisation des dashboards et appels API (dont les réconciliations OpenTofu). |
| **Erreurs** | `rate(grafana_http_request_duration_seconds_count{status_code=~"5.."}[5m])` | Les erreurs 5xx signalent un problème de datasource, de plugin (`infinity`) ou d'instabilité interne. |
| **Latence** | `probe_duration_seconds`, `grafana_http_request_duration_seconds` | Détecte une lenteur de chargement de l'interface ou des plugins backend. |
| **Saturation** | `container_memory_working_set_bytes` (limite `512Mi`) | Indispensable depuis l'ajout du plugin `yesoreyeram-infinity-datasource` pour prévenir les `OOMKilled`. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe `/api/health`.
* **Orange (`WARN`)** : erreurs HTTP 5xx Grafana > **0.5 req/s** sur 5 minutes, ou latence probe > 500ms.
* **Vert (`OK`)** : `/api/health` OK et absence d'erreurs 5xx.
