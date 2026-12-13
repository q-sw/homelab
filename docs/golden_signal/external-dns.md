# External DNS (IaaS)

* **Service** : `iaas`
* **Dashboard Grafana** : `composant-detail` (`var-service=iaas&var-component=external-dns`)
* **Collecte** : `ServiceMonitor/external-dns` (`:7979/metrics`), Blackbox Probe HTTP sur
  `http://external-dns.external-dns.svc.cluster.local:7979/healthz`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/healthz`), `external_dns_controller_last_sync_timestamp_seconds` | Garantit que le contrôleur synchronise en continu les `HTTPRoute` vers `etcd` / CoreDNS. |
| **Trafic** | `external_dns_registry_a_records`, `external_dns_source_endpoints_total` | Confirme que les enregistrements `*.homelab.local` sont bien découverts et publiés. |
| **Erreurs** | `rate(external_dns_registry_errors_total[5m])`, `rate(external_dns_source_errors_total[5m])` | Toute erreur source ou registry empêche les nouveaux services d'être résolvables en DNS. |
| **Latence** | `probe_duration_seconds` | Suit le temps de réponse de l'endpoint de santé d'ExternalDNS. |
| **Saturation** | Métriques `cAdvisor` dans le namespace `external-dns` (`external-dns`, `coredns`, `etcd`) | Surveille l'empreinte CPU/RAM de la pile DNS. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe HTTP `/healthz`.
* **Orange (`WARN`)** : erreurs source ou registry > **0** sur 5 minutes, ou latence probe > 500ms.
* **Vert (`OK`)** : probe `/healthz` OK et aucune erreur de synchronisation DNS.
