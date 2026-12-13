# Golden Signals & Observabilité des Services

Cette section documente, composant par composant, **ce qui est monitoré** dans le homelab et **pourquoi** chaque
signal a été choisi pour piloter la couleur des graphes Grafana (`Services` / `Composants`) ainsi que les alertes
Alertmanager.

## Principe des 4 Golden Signals

Inspirée des pratiques SRE, la santé réelle de chaque composant repose sur quatre dimensions complémentaires :

| Signal | Question posée | Exemples concrets |
| :--- | :--- | :--- |
| **Trafic** | Le composant reçoit-il et traite-t-il de l'activité ? | Requêtes API Server, paquets Cilium, réconciliations Flux, lignes ingérées Loki |
| **Erreurs** | Des opérations échouent-elles ? | Pods `CrashLoopBackOff`, drops policy Cilium, erreurs HTTP 5xx, échecs de réconciliation |
| **Latence** | Le composant répond-il assez vite ? | Latence probe Blackbox (`> 500ms`), p95 API Server / PromQL / LogQL / webhook Kyverno |
| **Saturation** | Une ressource approche-t-elle de sa limite ? | Pression des maps BPF Cilium, RAM/CPU des nœuds et pods, profondeur des workqueues |

## Architecture de collecte et de scoring

1. **Collecte** :
   * **Grafana Alloy** découvre automatiquement les `ServiceMonitor` et `PodMonitor` (`iaas-monitors.yaml`,
     `paas-monitors.yaml`, `obs-forge-monitors.yaml`) et pousse les métriques dans Prometheus via `remote_write`.
   * **Blackbox Exporter** exécute les CRDs `Probe` générées par OpenTofu (`terraform/graph-services/probes.tf`).
2. **Normalisation (`PrometheusRule` `graph-services-status`)** :
   * Chaque composant est évalué sur `component:gs_availability`, `component:gs_errors`, `component:gs_latency`
     et `component:gs_saturation`.
   * `component:status = max(...)` produit un score unique : **`0` (`green` / OK)**, **`1` (`orange` / WARN)**,
     **`2` (`red` / DOWN)**.
   * `service:status = max by (service) (component:status)` propage la pire sévérité au graphe global `Services`.
3. **Alerting (`service_graph_alerts`)** :
   * `ServiceComponentDown` (`critical`, `for: 2m`) et `ServiceComponentDegraded` (`warning`, `for: 5m`).
   * 4 alertes ciblées par signal : `ComponentAvailabilityCritical`, `ComponentErrorsHigh`, `ComponentLatencyHigh`,
     `ComponentSaturationHigh`.

## Navigation dans Grafana

* **Niveau 1 — Services** : `http://grafana.homelab.local/d/services/services`
* **Niveau 2 — Composants** : `http://grafana.homelab.local/d/composants/composants`
* **Niveau 3 — Diagnostic** : clic sur un composant → dashboard Golden Signals dédié (`gs-*`) ou fallback générique
  `composant-detail`.
