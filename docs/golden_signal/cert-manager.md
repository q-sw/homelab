# cert-manager (PaaS)

* **Service** : `paas`
* **Dashboard Grafana** : `gs-cert-manager` (`http://grafana.homelab.local/d/gs-cert-manager/golden-signals-cert-manager`)
* **Collecte** : `ServiceMonitor/cert-manager` (`:9402/metrics` sur controller, webhook, cainjector), `kube-state-metrics`
  et `cAdvisor`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `kube_pod_status_ready{namespace="cert-manager",condition="true"}` | Assure que le controller, le webhook de validation et le `cainjector` sont opérationnels pour émettre et renouveler les certificats TLS. |
| **Trafic** | `rate(certmanager_controller_sync_call_count[5m])` | Suit l'activité de synchronisation des objets `Certificate`, `Issuer` et `CertificateRequest`. |
| **Erreurs** | `certmanager_certificate_ready_status{condition="False"}`, `certmanager_certificate_expiration_timestamp_seconds` | Un certificat non-Ready ou proche de l'expiration (< 14 jours) annonce une panne TLS imminente. |
| **Latence** | `certmanager_http_acme_client_request_duration_seconds_bucket` (p95) | Permet d'identifier des lenteurs côté autorité de certification (ACME / Vault PKI). |
| **Saturation** | `container_memory_working_set_bytes{namespace="cert-manager"}` | Surveille la consommation mémoire des 3 pods `cert-manager`. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : pod `cert-manager` non-Ready ou au moins un certificat en `condition="False"`.
* **Orange (`WARN`)** : au moins un certificat expirant dans moins de **14 jours**.
* **Vert (`OK`)** : tous les pods Ready et certificats valides.
