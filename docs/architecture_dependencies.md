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
        CERT_MGR["cert-manager<br/>(Certificats & CRDs cert-manager)"]
        OBSERVABILITY["observability<br/>(Prometheus, Loki, Tempo, Alloy, Metrics-Server)"]
        GITEA["gitea<br/>(Service Forge Git & HTTPRoute)"]
        RADAR["radar<br/>(UI Visualisation FluxCD & HTTPRoute)"]
    end

    GW_API -->|"dependsOn"| CILIUM
    CILIUM -->|"dependsOn"| EXT_DNS
    CILIUM -->|"dependsOn"| CERT_MGR
    CILIUM -->|"dependsOn"| OBSERVABILITY
    EXT_DNS -->|"dependsOn"| GITEA
    EXT_DNS -->|"dependsOn"| RADAR
```

---

## 2. 📝 Explication détaillée des étapes de dépendance

### Étape 1 : `gateway-api` (Niveau 0)

* **Description :** Déploie les définitions de ressources personnalisées (CRD) standard Kubernetes Gateway API.
* **Dépendance :** Aucune.
* **Raison :** Les CRDs Gateway API (`GatewayClass`, `Gateway`, `HTTPRoute`) doivent exister dans le cluster
  avant que le contrôleur Cilium ne tente d'initialiser son module Gateway API.

### Étape 2 : `cilium` (Niveau 1 - IaaS)

* **Description :** Déploie le CNI Cilium, la gestion IPAM L2 Announcements (`172.18.100.0/24`) et le contrôleur
  Gateway API.
* **Dépendance :** `dependsOn: [{ name: gateway-api }]`
* **Raison :** Cilium active son contrôleur Gateway API natif et enregistre la `GatewayClass` ainsi que la `Gateway`
  globale (`global-gateway`). Il attribue l'IP LoadBalancer `172.18.100.1`.

### Étape 2.1 : `reloader` (Niveau 1 - IaaS)

* **Description :** Déploie le contrôleur Stakater Reloader pour surveiller les ConfigMaps et Secrets et automatiser
  le redémarrage (rolling update) des pods lors de mises à jour.
* **Dépendance :** `dependsOn: [{ name: cilium }]`
* **Raison :** Fournit un mécanisme universel de rechargement automatique pour tous les composants IaaS/PaaS annotés.

### Étape 3 : `cert-manager` (Niveau 2 - PaaS)

* **Description :** Déploie l'opérateur `cert-manager` (v1.21.1) et les CRDs de gestion de certificats TLS.
* **Dépendance :** `dependsOn: [{ name: cilium }]`
* **Raison :** Requiert uniquement la présence du CNI Cilium pour la connectivité réseau des pods et peut démarrer
  indépendamment de la pile DNS pour signer des certificats internes.

### Étape 4 : `observability` (Niveau 2 - PaaS)

* **Description :** Déploie la stack complète d'observabilité (Kube-Prometheus-Stack, Loki, Tempo, Grafana Alloy,
  Metrics-Server) et expose les `HTTPRoute` pour `grafana.homelab.local`, `prometheus.homelab.local` et
  `alertmanager.homelab.local`.
* **Dépendance :** `dependsOn: [{ name: cilium }]`
* **Raison :** Permet la collecte rapide des métriques système, des logs de conteneurs et des traces dès la mise en
  place du réseau CNI.

### Étape 4.1 : `vault` (Niveau 2 - PaaS)

* **Description :** Déploie le cluster HashiCorp Vault en mode HA (Raft) avec auto-initialisation, auto-unseal via Sidecar
  et expose l'interface `vault.homelab.local`.
* **Dépendance :** `dependsOn: [{ name: cilium }]`
* **Raison :** Fournit la gestion centralisée des secrets et la gestion des tokens de sécurité pour la plateforme.

### Étape 5 : `external-dns` (Niveau 2 - IaaS)

* **Description :** Déploie le StatefulSet `etcd`, le serveur DNS `CoreDNS` et l'opérateur `ExternalDNS`.
* **Dépendance :** `dependsOn: [{ name: cilium }]`
* **Raison :** CoreDNS requiert une adresse IP LoadBalancer dédiée (`172.18.100.53`) fournie par Cilium IPAM L2.
  ExternalDNS écoute les événements `HTTPRoute` créés par l'infrastructure Gateway API.

### Étape 6 : `gitea` (Niveau 3 - PaaS)

* **Description :** Déploie le service applicatif Gitea et sa ressource `HTTPRoute` (`git.homelab.local`).
* **Dépendance :** `dependsOn: [{ name: external-dns }]`
* **Raison :** Garantit que la pile DNS est fonctionnelle pour enregistrer immédiatement l'hôte `git.homelab.local`
  dans `etcd` au moment où la route est appliquée.

### Étape 7 : `radar` (Niveau 3 - PaaS)

* **Description :** Déploie l'interface visuelle Radar pour FluxCD et sa ressource `HTTPRoute` (`radar.homelab.local`).
* **Dépendance :** `dependsOn: [{ name: external-dns }]`
* **Raison :** Requiert que la stack DNS et Gateway API soient prêtes pour exposer la GUI Radar et enregistrer
  automatiquement le domaine `radar.homelab.local`.

### Étape 8 : `homer` (Niveau 3 - PaaS)

* **Description :** Déploie le tableau de bord unifié Homer et sa ressource `HTTPRoute` (`homer.homelab.local`).
* **Dépendance :** `dependsOn: [{ name: external-dns }]`
* **Raison :** Centralise tous les liens d'accès de la plateforme et requiert que le système DNS soit opérationnel.

### Étape 9 : `kyverno` (Niveau 3 - PaaS)

* **Description :** Moteur de politiques de sécurité (Policy Engine), de validation et de génération de rapports.
* **Dépendance :** `dependsOn: [{ name: cilium }]`
* **Raison :** Sécurise le cluster via des contrôleurs de validation/mutation et envoie les télémétries aux agents de monitoring.

### Étape 10 : `woodpecker` (Niveau 3 - PaaS)

* **Description :** Moteur d'intégration continue (CI) découplé (Server & Agent).
* **Dépendance :** `dependsOn: [{ name: gitea }]`
* **Raison :** Requiert l'authentification OAuth2 et la connectivité réseau avec la forge Git locale Gitea.

### Étape 11 : `tofu-controller` (Niveau 3 - PaaS)

* **Description :** Contrôleur GitOps OpenTofu/Terraform autonome pour l'orchestration de code IaC dans FluxCD.
* **Dépendance :** `dependsOn: [{ name: cilium }]`
* **Raison :** Fournit le moteur de réconciliation HCL et de détection de dérive (drift detection) dans le cluster.

### Étape 12 : `vault-config` (Niveau 4 - PaaS)

* **Description :** Ressource `OpenTofu` gérant la configuration déclarative de Vault (KV Store v2, politiques HCL, rôles).
* **Dépendance :** `dependsOn: [{ name: vault }, { name: tofu-controller }]`
* **Raison :** Exécute automatiquement `tofu apply` sur `./terraform/vault` après l'initialisation de Vault et de Tofu Controller.

---

## 3. 🌐 Flux de données et d'exécution au Runtime

```mermaid
sequenceDiagram
    autonumber
    participant Client as Client Host
    participant CoreDNS as CoreDNS (172.18.100.53)
    participant ETCD as etcd
    participant Envoy as Cilium Gateway (172.18.100.1)
    participant Gitea as Service Gitea (git.homelab.local)
    participant Radar as Service Radar (radar.homelab.local)

    Client->>CoreDNS: Resolution DNS: radar.homelab.local
    CoreDNS->>ETCD: Requete plugin etcd (/skydns)
    ETCD-->>CoreDNS: Retourne IP A: 172.18.100.1
    CoreDNS-->>Client: Reponse DNS: 172.18.100.1
    Client->>Envoy: Requete HTTP GET http://radar.homelab.local
    Envoy->>Radar: Routing HTTPRoute vers radar:9000
    Radar-->>Envoy: Reponse HTTP 200 OK (UI Radar)
    Envoy-->>Client: Reponse finale HTTP
```
