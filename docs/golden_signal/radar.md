# Radar (PaaS)

* **Service** : `paas`
* **Dashboard Grafana** : `composant-detail` (`var-service=paas&var-component=radar`)
* **Collecte** : Blackbox Probe HTTP sur `http://radar.radar.svc.cluster.local:9280/`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success`, `probe_http_status_code` | Radar expose l'interface visuelle FluxCD (`http://radar.homelab.local`) sur le port `9280`. La probe garantit que l'UI reste accessible. |
| **Erreurs** | `probe_success == 0`, `probe_http_status_code` | Détecte une indisponibilité de l'application ou une erreur HTTP. |
| **Latence** | `probe_duration_seconds`, `probe_http_duration_seconds` | Mesure la réactivité du serveur HTTP Radar. |
| **Saturation** | Métriques `cAdvisor` sur le namespace `radar` | Surveille la consommation CPU/RAM du pod Radar. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : `probe_success == 0`.
* **Orange (`WARN`)** : latence probe > **500ms**.
* **Vert (`OK`)** : HTTP 200 en moins de 500ms.
