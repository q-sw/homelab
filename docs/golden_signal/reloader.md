# Reloader (IaaS)

* **Service** : `iaas`
* **Dashboard Grafana** : `composant-detail` (`var-service=iaas&var-component=reloader`)
* **Collecte** : `kube-state-metrics` et `cAdvisor` sur le namespace `reloader`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `kube_pod_status_ready{namespace="reloader",condition="true"}` | Reloader n'expose pas de Service HTTP par défaut ; sa readiness Kubernetes assure que les changements de `ConfigMap`/`Secret` continuent de déclencher les rollouts. |
| **Erreurs** | Redémarrages et états `Waiting`/`CrashLoopBackOff` via `kube-state-metrics` | Identifie un contrôleur qui échoue à watcher l'API Kubernetes (RBAC ou OOM). |
| **Saturation** | `container_memory_working_set_bytes{namespace="reloader"}` | Permet de repérer une dérive mémoire du contrôleur. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : pod `reloader` non-Ready.
* **Vert (`OK`)** : pod `reloader` en état Ready.
