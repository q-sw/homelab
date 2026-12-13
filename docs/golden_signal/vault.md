# HashiCorp Vault (PaaS)

* **Service** : `paas`
* **Dashboard Grafana** : `gs-vault` (`http://grafana.homelab.local/d/gs-vault/golden-signals-vault`)
* **Collecte** : `ServiceMonitor/vault` sur `vault-internal:8200/v1/sys/metrics?format=prometheus`, Blackbox Probe HTTP
  sur `http://vault.vault.svc.cluster.local:8200/v1/sys/health?standbyok=true`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (`/v1/sys/health?standbyok=true`), `vault_core_active` | Vérifie que Vault est initialisé, descellé (`unsealed`) et qu'un leader Raft est élu. Le paramètre `standbyok=true` évite les faux positifs HTTP 429 sur les nœuds standby HA. |
| **Trafic** | `rate(vault_barrier_get_count[5m])`, `vault_barrier_put_count`, `vault_barrier_list_count` | Mesure le volume d'accès aux secrets (lecture/écriture dans le stockage chiffré Raft). |
| **Erreurs** | `probe_http_status_code`, `vault_core_in_flight_requests` | Un code HTTP 503 indique un Vault scellé ; une accumulation de requêtes en vol signale un blocage du backend Raft. |
| **Latence** | `vault_barrier_get` (p50/p90/p99), `probe_duration_seconds` | Détecte une dégradation du chiffrement/déchiffrement ou du disque sous-jacent Raft. |
| **Saturation** | `container_memory_working_set_bytes{namespace="vault"}` | Surveille l'empreinte mémoire des pods Vault (critique pour éviter un OOM qui rescellerait le nœud). |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de la probe `/v1/sys/health?standbyok=true` (Vault scellé ou injoignable).
* **Orange (`WARN`)** : latence probe > **500ms**.
* **Vert (`OK`)** : Vault descellé et réactif.
