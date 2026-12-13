# Gateway API (IaaS)

* **Service** : `iaas`
* **Dashboard Grafana** : `composant-detail` (`var-service=iaas&var-component=gateway-api`)
* **Collecte** : `ServiceMonitor/cilium-envoy` (`:9964/metrics`), Blackbox Probe TCP sur
  `cilium-gateway-global-gateway.kube-system.svc.cluster.local:80`.

## Ce qui est monitoré et pourquoi

| Golden Signal | Métriques suivies | Pourquoi |
| :--- | :--- | :--- |
| **Disponibilité** | `probe_success` (TCP sur le LoadBalancer `global-gateway:80`) | Vérifie que le point d'entrée Envoy accepte bien les connexions entrantes pour tous les domaines `*.homelab.local`. |
| **Trafic** | `rate(envoy_http_downstream_rq_total[5m])` | Suit le volume global de requêtes HTTP traversant la Gateway. |
| **Erreurs** | `rate(envoy_http_downstream_rq_xx{envoy_response_code_class="5"}[5m])` | Les réponses 5xx côté Envoy indiquent des backends injoignables, des timeouts ou une mauvaise configuration de route. |
| **Latence** | `probe_duration_seconds` | Mesure la réactivité de l'établissement de connexion vers le proxy Envoy. |
| **Saturation** | Métriques `cAdvisor` sur les pods `cilium-envoy` | Détecte une montée en charge mémoire ou CPU du proxy d'entrée. |

## Seuils & impact sur la couleur

* **Rouge (`DOWN`)** : échec de connexion TCP sur `cilium-gateway-global-gateway:80`.
* **Orange (`WARN`)** : taux d'erreurs HTTP 5xx Envoy > **1 req/s** sur 5 minutes, ou latence probe > 500ms.
* **Vert (`OK`)** : connexion TCP OK et taux de 5xx nul/négligeable.
