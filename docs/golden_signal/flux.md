# FluxCD (IaaS)

* **Service** : `iaas`
* **Dashboard Grafana** : `gs-flux` (`http://grafana.homelab.local/d/gs-flux/golden-signals-fluxcd`)
* **Collecte** : `PodMonitor/flux-controllers` (`:8080/metrics` sur `source-controller`, `kustomize-controller`,
  `helm-controller`, `notification-controller`), `kube-state-metrics` et `cAdvisor`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `kube_pod_status_ready{namespace="flux-system",pod=~"(source\|kustomize\|helm\|notification)-controller-.*"}` | Si un contrôleur Flux tombe, la réconciliation GitOps du cluster s'arrête. *(Pas de probe TCP externe à cause de la `NetworkPolicy` par défaut de `flux-system`.)* |
| **Trafic** | `rate(controller_runtime_reconcile_total{namespace="flux-system"}[5m])` | Mesure la fréquence des boucles de réconciliation GitOps par contrôleur. |
| **Erreurs** | `rate(controller_runtime_reconcile_errors_total{namespace="flux-system"}[5m])` | Signale des manifests invalides, des chart Helm en échec ou une perte de connexion à Gitea. |
| **Latence** | `controller_runtime_reconcile_time_seconds_bucket` (p95) | Détecte des réconciliations anormalement lentes (ex. téléchargement chart ou apply bloqué). |
| **Saturation** | `workqueue_depth{namespace="flux-system"}`, `container_memory_working_set_bytes{namespace="flux-system"}` | Une file d'attente qui grossit indique que les workers Flux ne suivent plus le rythme des changements. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : au moins un des 4 contrôleurs FluxCD non-Ready.
* **Orange (`WARN`)** : taux d'erreurs de réconciliation > **0.2/s** sur 5 minutes.
* **Vert (`OK`)** : les 4 contrôleurs Ready et taux d'erreurs sous le seuil.
