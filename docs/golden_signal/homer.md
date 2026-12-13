# Homer (PaaS)

* **Service** : `paas`
* **Dashboard Grafana** : `composant-detail` (`var-service=paas&var-component=homer`)
* **Collecte** : Blackbox Probe HTTP sur `http://homer.homer.svc.cluster.local:80/`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success`, `probe_http_status_code` | Homer est le portail d'entrée du homelab (`http://homer.homelab.local`) ; la probe HTTP 2xx valide que le serveur statique répond correctement. |
| **Erreurs** | `probe_success == 0`, `probe_http_status_code != 200` | Détecte une coupure du service, un crash pod ou une erreur de configuration du portail. |
| **Latence** | `probe_duration_seconds`, `probe_http_duration_seconds` par phase | Permet de distinguer un délai DNS/TCP d'une lenteur applicative. |
| **Saturation** | Métriques `cAdvisor` sur le namespace `homer` | Surveille l'empreinte ressources du serveur web léger. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : `probe_success == 0` (HTTP KO ou connexion refusée).
* **Orange (`WARN`)** : latence probe > **500ms**.
* **Vert (`OK`)** : HTTP 200 en moins de 500ms.
