# Gitea (Forge)

* **Service** : `forge`
* **Dashboard Grafana** : `gs-gitea` (`http://grafana.homelab.local/d/gs-gitea/golden-signals-gitea`)
* **Collecte** : `ServiceMonitor/gitea` (`:3000/metrics`), Blackbox Probe HTTP sur
  `http://gitea-http.gitea.svc.cluster.local:3000/api/healthz`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/api/healthz`), `probe_http_status_code` | Gitea héberge le dépôt GitOps source de FluxCD (`home-lab.git`) et sert de fournisseur OAuth2 à Woodpecker CI. |
| **Trafic** | `gitea_repositories`, `gitea_users`, `gitea_webhooks`, `gitea_hooktasks` | Suit l'activité de la forge et l'envoi des webhooks déclenchant les pipelines CI. |
| **Erreurs** | `probe_success == 0`, `probe_http_status_code != 200` | Détecte une panne de la base SQLite ou du serveur HTTP Gitea. |
| **Latence** | `probe_duration_seconds`, `probe_http_duration_seconds` par phase | Mesure le temps de réponse de l'API Gitea (DNS, TCP, traitement serveur). |
| **Saturation** | `container_memory_working_set_bytes{namespace="gitea"}` | Surveille l'empreinte mémoire du pod Gitea lors des opérations Git et webhooks. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe `/api/healthz`.
* **Orange (`WARN`)** : latence probe > **500ms**.
* **Vert (`OK`)** : `/api/healthz` HTTP 200 en moins de 500ms.
