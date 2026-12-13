# Woodpecker CI (Forge)

* **Service** : `forge`
* **Dashboard Grafana** : `composant-detail` (`var-service=forge&var-component=woodpecker`)
* **Collecte** : Blackbox Probe HTTP sur `http://woodpecker-server.woodpecker.svc.cluster.local:80/healthz`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/healthz`), `probe_http_status_code` (HTTP 204 attendu) | Woodpecker CI orchestre les pipelines (notamment le build de la documentation MkDocs). |
| **Erreurs** | `probe_success == 0`, erreurs HTTP | Signale une panne du serveur Woodpecker ou une perte de connexion à sa base de données. |
| **Latence** | `probe_duration_seconds`, `probe_http_duration_seconds` | Mesure la réactivité du serveur CI. |
| **Saturation** | `container_memory_working_set_bytes{namespace="woodpecker"}` | Suit la consommation CPU/RAM du serveur et des agents lors des builds. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe `/healthz`.
* **Orange (`WARN`)** : latence probe > **500ms**.
* **Vert (`OK`)** : `/healthz` HTTP 2xx (204) en moins de 500ms.
