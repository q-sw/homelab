# Tofu Controller (PaaS)

* **Service** : `paas`
* **Dashboard Grafana** : `composant-detail` (`var-service=paas&var-component=tofu-controller`)
* **Collecte** : `PodMonitor/tofu-controller` (`:8080/metrics` dans `flux-system`), `kube-state-metrics` et `cAdvisor`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `kube_pod_status_ready{namespace="flux-system",pod=~"tofu-controller-.*",condition="true"}` | Tofu Controller pilote la configuration déclarative de Vault (`vault-config`) et des dashboards/probes Grafana (`graph-services`). |
| **Trafic** | `rate(controller_runtime_reconcile_total{namespace="flux-system",controller="terraform"}[5m])` | Suit la cadence des réconciliations OpenTofu (plan / apply / drift detection). |
| **Erreurs** | `rate(controller_runtime_reconcile_errors_total{namespace="flux-system",controller="terraform"}[5m])` | Alerte sur les échecs de `Plan` ou `Apply` (ex. erreur RBAC, API Grafana ou Vault indisponible). |
| **Latence** | `controller_runtime_reconcile_time_seconds_bucket{controller="terraform"}` | Mesure la durée des cycles Plan/Apply dans les pods `tf-runner`. |
| **Saturation** | `container_memory_working_set_bytes{namespace="flux-system",pod=~"tofu-controller-.*"}` | Surveille la mémoire du contrôleur lors des réconciliations simultanées. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : pod `tofu-controller` non-Ready.
* **Orange (`WARN`)** : taux d'erreurs de réconciliation `terraform` > **0.2/s** sur 5 minutes.
* **Vert (`OK`)** : pod Ready et réconciliations OpenTofu sans erreur.
