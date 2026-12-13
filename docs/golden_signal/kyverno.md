# Kyverno (PaaS)

* **Service** : `paas`
* **Dashboard Grafana** : `gs-kyverno` (`http://grafana.homelab.local/d/gs-kyverno/golden-signals-kyverno`)
* **Collecte** : `ServiceMonitor` natifs du chart Kyverno (`admission-controller`, `background-controller`,
  `cleanup-controller`, `reports-controller`), `kube-state-metrics` et `cAdvisor`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `kube_pod_status_ready{namespace="kyverno",condition="true"}`, `kyverno_policy_rule_info_total` | Un contrôleur d'admission ou de background KO empêche l'application des `ClusterPolicy` (notamment la synchro automatique des secrets vers `flux-system`). |
| **Trafic** | `rate(kyverno_admission_requests_total[5m])`, `rate(kyverno_controller_reconcile_total[5m])` | Mesure la charge du webhook d'admission et des scans en arrière-plan. |
| **Erreurs** | `rate(kyverno_policy_results_total{rule_result=~"fail\|error"}[5m])` | Détecte les violations de politiques de sécurité ou les règles Kyverno en erreur (ex. RBAC manquant pour cloner un secret). |
| **Latence** | `kyverno_admission_review_duration_seconds_bucket` (p95), `kyverno_policy_execution_duration_seconds_bucket` | Le webhook Kyverno étant sur le chemin critique de l'API Server, une latence élevée ralentit toute création de ressource K8s. |
| **Saturation** | `container_memory_working_set_bytes{namespace="kyverno"}` | Surveille la RAM des 4 contrôleurs Kyverno lors des scans de cluster. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : au moins un pod Kyverno non-Ready.
* **Orange (`WARN`)** : taux de résultats `fail`/`error` > **0.5/s** sur 5 minutes.
* **Vert (`OK`)** : tous les pods Ready et aucune erreur anormale sur les politiques.
