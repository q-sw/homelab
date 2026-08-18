# Dépendances des Composants de l'Infrastructure GitOps

Ce document décrit l'arbre de dépendances déclaratif géré par FluxCD pour
l'initialisation ordonnée des composants d'infrastructure (`iaas`) et applicatifs (`paas`).

---

## 1. 🔗 Graphe de dépendances FluxCD (`dependsOn`)

Le diagramme ci-dessous illustre l'ordre de réconciliation et de readiness strict
défini dans les manifests Kustomization FluxCD (`flux/clusters/kind-cluster-1/`).

```mermaid
flowchart TD
    subgraph Infrastructure ["IaaS (Infrastructure as a Service)"]
        GW_API["1. gateway-api<br/>(CRDs Gateway API v1.3.0)"]
        CILIUM["2. cilium<br/>(CNI, L2 Announcements, IPAM, Envoy)"]
        EXT_DNS["3. external-dns<br/>(etcd, CoreDNS, ExternalDNS)"]
    end

    subgraph Platform ["PaaS (Platform as a Service)"]
        GITEA["4. gitea<br/>(Service Forge Git & HTTPRoute)"]
    end

    GW_API -->|"dependsOn"| CILIUM
    CILIUM -->|"dependsOn"| EXT_DNS
    EXT_DNS -->|"dependsOn"| GITEA
```

---

## 2. 📝 Explication détaillée des étapes de dépendance

### Étape 1 : `gateway-api` (Niveau 0)

* **Description :** Déploie les définitions de ressources personnalisées (CRD) standard Kubernetes Gateway API.
* **Dépendance :** Aucune.
* **Raison :** Les CRDs Gateway API (`GatewayClass`, `Gateway`, `HTTPRoute`) doivent exister dans le cluster
  avant que le contrôleur Cilium ne tente d'initialiser son module Gateway API.

### Étape 2 : `cilium` (Niveau 1)

* **Description :** Déploie le CNI Cilium, la gestion IPAM LoadBalancer, les politiques L2 Announcement et Envoy.
* **Dépendance :** `dependsOn: [{ name: gateway-api }]`
* **Raison :** Cilium active son contrôleur Gateway API natif et enregistre la `GatewayClass` ainsi que la `Gateway`
  globale (`global-gateway`). Il attribue l'IP LoadBalancer `172.18.100.1`.

### Étape 3 : `external-dns` (Niveau 2)

* **Description :** Déploie le StatefulSet `etcd`, le serveur DNS `CoreDNS` et l'opérateur `ExternalDNS`.
* **Dépendance :** `dependsOn: [{ name: cilium }]`
* **Raison :** CoreDNS requiert une adresse IP LoadBalancer dédiée (`172.18.100.53`) fournie par Cilium IPAM L2.
  ExternalDNS écoute les événements `HTTPRoute` créés par l'infrastructure Gateway API.

### Étape 4 : `gitea` (Niveau 3 - PaaS)

* **Description :** Déploie le service applicatif Gitea et sa ressource `HTTPRoute` (`git.homelab.local`).
* **Dépendance :** `dependsOn: [{ name: external-dns }]`
* **Raison :** Garantit que la pile DNS est fonctionnelle pour enregistrer immédiatement l'hôte `git.homelab.local`
  dans `etcd` au moment où la route est appliquée.

---

## 3. 🌐 Flux de données et d'exécution au Runtime

```mermaid
sequenceDiagram
    autonumber
    participant Client as Client Host
    participant CoreDNS as CoreDNS (172.18.100.53)
    participant ETCD as etcd
    participant Envoy as Cilium Gateway (172.18.100.1)
    participant Gitea as Service Gitea (Port 3000)

    Client->>CoreDNS: Resolution DNS: git.homelab.local
    CoreDNS->>ETCD: Requete plugin etcd (/skydns)
    ETCD-->>CoreDNS: Retourne IP A: 172.18.100.1
    CoreDNS-->>Client: Reponse DNS: 172.18.100.1
    Client->>Envoy: Requete HTTP GET http://git.homelab.local
    Envoy->>Gitea: Routing HTTPRoute vers gitea-http:3000
    Gitea-->>Envoy: Reponse HTTP 200 OK / 303 Redirect
    Envoy-->>Client: Reponse finale HTTP
```
