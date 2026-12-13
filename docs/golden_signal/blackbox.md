# Blackbox Exporter (Observability)

* **Service** : `observability`
* **Dashboard Grafana** : `composant-detail` (`var-service=observability&var-component=blackbox`)
* **Collecte** : Blackbox Probe HTTP sur `http://prometheus-blackbox-exporter.observability.svc.cluster.local:9115/healthz`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/healthz` sur `:9115`) | Blackbox Exporter exécute toutes les sondes synthétiques HTTP/TCP du cluster ; sa propre santé garantit la fiabilité des autres probes. |
| **Erreurs** | `probe_success == 0` | Si Blackbox tombe, toutes les probes synthétiques passent en erreur simultanément. |
| **Latence** | `probe_duration_seconds` | Vérifie que le prober répond instantanément sans contention. |
| **Saturation** | `container_memory_working_set_bytes{pod=~"prometheus-blackbox-exporter.*"}` | Contrôle l'empreinte légère (`64Mi` limit) du prober. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe `/healthz`.
* **Orange (`WARN`)** : latence probe > **500ms**.
* **Vert (`OK`)** : `/healthz` HTTP 200 en moins de 500ms.
