# Docs — MkDocs Server (Forge)

* **Service** : `forge`
* **Dashboard Grafana** : `composant-detail` (`var-service=forge&var-component=docs`)
* **Collecte** : Blackbox Probe HTTP sur `http://docs.docs.svc.cluster.local:80/`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success`, `probe_http_status_code` | Vérifie que le site statique de documentation (`http://docs.homelab.local`) est bien servi après build par Woodpecker CI. |
| **Erreurs** | `probe_success == 0`, état pod (`ImagePullBackOff` tant que l'image n'est pas buildée) | Met immédiatement en évidence une image absente ou un échec du serveur web statique. |
| **Latence** | `probe_duration_seconds`, `probe_http_duration_seconds` | Contrôle la rapidité de réponse du serveur statique. |
| **Saturation** | `container_memory_working_set_bytes{namespace="docs"}` | Surveille l'empreinte mémoire du conteneur web. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : `probe_success == 0` (connexion refusée ou pod non-Ready).
* **Orange (`WARN`)** : latence probe > **500ms**.
* **Vert (`OK`)** : HTTP 200 en moins de 500ms.
