# Homelab Local - Infrastructure Kubernetes (Kind, Cilium, ExternalDNS, FluxCD, Gitea, Vault)

Ce dépôt contient la configuration Infrastructure as Code (IaC) et les définitions
de services pour un environnement de démonstration / Homelab local basé sur **Kubernetes (Kind)**
et automatisé en **GitOps avec FluxCD**.

> L'ensemble de la documentation du projet est générée par IA (Gemeni 3.6 flash)
---

## 🏗️ Architecture

```mermaid
flowchart TD
    subgraph Client ["Machine Hôte"]
        Host["Client Host<br/>DNS: 172.18.100.53"]
    end

    subgraph GitOps ["GitOps Engine"]
        Flux["FluxCD Controller<br/>(GitSync & Reconcile)"]
    end

    subgraph DNS_Stack ["Namespace: external-dns"]
        CoreDNS["CoreDNS<br/>IP LB: 172.18.100.53"]
        ETCD["etcd<br/>Stockage /skydns"]
        ExtDNS["ExternalDNS Controller"]
    end

    subgraph Gateway_Stack ["Cilium Gateway API"]
        Gateway["Cilium Gateway Envoy<br/>IP LB: 172.18.100.1"]
        HTTPRoutes["HTTPRoutes<br/>git / hubble / radar / grafana / prometheus / alertmanager / vault"]
    end

    subgraph Apps ["Services Kubernetes"]
        GiteaService["gitea-http (port 3000)"]
        HubbleService["hubble-ui (port 80)"]
        RadarService["radar (port 9000)"]
        GrafanaService["grafana (port 80)"]
        PrometheusService["prometheus (port 9090)"]
        AlertmanagerService["alertmanager (port 9093)"]
        VaultService["vault (port 8200)"]
    end

    Host -->|"1. Requêtes DNS (*.homelab.local)"| CoreDNS
    CoreDNS -->|"2. Lecture plugins etcd"| ETCD
    Host -->|"3. Requetes HTTP"| Gateway
    Gateway -->|"Routing Hostname"| HTTPRoutes
    HTTPRoutes -->|"Trafic HTTP"| GiteaService
    HTTPRoutes -->|"Trafic HTTP"| HubbleService
    HTTPRoutes -->|"Trafic HTTP"| RadarService
    HTTPRoutes -->|"Trafic HTTP"| GrafanaService
    HTTPRoutes -->|"Trafic HTTP"| PrometheusService
    HTTPRoutes -->|"Trafic HTTP"| AlertmanagerService
    HTTPRoutes -->|"Trafic HTTP"| VaultService
    ExtDNS -->|"4. Synchro auto des enregistrements"| ETCD
    Flux -->|"Gestion declarative GitOps"| DNS_Stack
    Flux -->|"Gestion declarative GitOps"| Gateway_Stack
```

### Composants principaux

* **Orchestration :** Kind (`cluster-home-1`)
* **GitOps Engine :** [FluxCD](https://fluxcd.io/)
  * Synchronisation et réconciliation automatique des composants d'infrastructure (`iaas`) et PaaS.
  * Dépendances ordonnées entre `gateway-api`, `cilium`, `external-dns`, `cert-manager`, `observability`,
    `vault`, `gitea` et `radar`.
* **CNI & Ingress / Gateway API :** [Cilium](https://cilium.io/)
  * Mode CNI autonome avec kube-proxy remplacé par Cilium.
  * **L2 Announcements & IPAM LoadBalancer :** Plage IP assignée `172.18.100.0/24`.
  * **Gateway API :** Controller Envoy gérant l'infrastucture d'Ingress via `Gateway` et `HTTPRoute`.
  * **Hubble UI :** Observabilité réseau et flux de données (`http://hubble.homelab.local`).
* **Gestion DNS Automatique :**
  * **ExternalDNS :** Détecte les hôtes dans les `HTTPRoute` et enregistre les entrées A dans `etcd`.
  * **etcd :** Base de données clé-valeur hébergeant les enregistrements DNS (`/skydns`).
  * **CoreDNS :** Serveur DNS exposé sur `172.18.100.53` résolvant `*.homelab.local` via `etcd`.
* **Gestion des Certificats :**
  * **cert-manager :** Gestionnaire de certificats X.509 et CRDs associés.
* **Gestion des Secrets & Sécurité :**
  * **HashiCorp Vault :** Cluster HA (Raft) avec auto-initialisation, auto-unseal via sidecar
    (`/scripts/autounseal.sh`) et interface web (`http://vault.homelab.local`).
* **Stack d'Observabilité PaaS :**
  * **Grafana :** Interface de visualisation (`http://grafana.homelab.local`).
  * **Prometheus :** Collecte des métriques (`http://prometheus.homelab.local`).
  * **Alertmanager :** Gestion des alertes (`http://alertmanager.homelab.local`).
  * **Loki :** Centralisation et agrégation des journaux de conteneurs.
  * **Tempo :** Distributeur de traces d'exécution OpenTelemetry.
  * **Grafana Alloy :** Agent de collecte télémétrique (Metrics, Logs, OTLP Traces).
  * **Metrics-Server :** Métriques de ressources système pour Kubernetes.
* **Applications & Outillage :**
  * **Gitea :** Service Forge Git accessible sur `http://git.homelab.local`.
  * **Radar UI :** Interface d'observabilité visuelle FluxCD accessible sur `http://radar.homelab.local`.
  * **Hubble UI :** Interface d'observabilité réseau accessible sur `http://hubble.homelab.local`.

---

## 🛠️ Prérequis

* [Nix](https://nixos.org/) avec le support des Flakes activé (optionnel mais recommandé).
* [Docker](https://www.docker.com/) en fonctionnement.
* Commandes système : `make`, `kind`, `kubectl`, `helm`, `flux`.

Pour charger directement l'environnement de développement complet (Tools: `kubectl`, `helm`, `flux`, `cfssl`, etc.) :

```bash
nix develop
```

---

## 🚀 Déploiement étape par étape

Toutes les étapes d'installation et de gestion sont automatisées via le `Makefile`.

### 1. Création du cluster Kind

```bash
make create-cluster-1
```

### 2. Déploiement du bootstrap GitOps (FluxCD)

Initialise le bootstrap de FluxCD pointant sur le dépôt Gitea local :

```bash
make flux-bootstrap-cluster-1
```

### 3. Inspection des ressources FluxCD

Consultez le guide de gestion [docs/fluxcd_guide.md](docs/fluxcd_guide.md) ainsi que la
carte des dépendances [docs/architecture_dependencies.md](docs/architecture_dependencies.md) :

```bash
# Vérifier toutes les ressources gérées par FluxCD
flux get all -A

# Afficher l'arbre des ressources Cilium, Vault ou Observability
flux tree kustomization cilium -n flux-system
flux tree kustomization vault -n flux-system
flux tree kustomization observability -n flux-system
```

---

## 🌐 Configuration du résolveur DNS hôte

Pour pouvoir résoudre les domaines `*.homelab.local` directement depuis la machine hôte vers `172.18.100.53` :

### Via `systemd-resolved` (Linux Ubuntu / Debian)

```bash
sudo resolvectl dns wlp2s0 172.18.100.53
sudo resolvectl domain wlp2s0 ~homelab.local
```

### Test de résolution & accès HTTP

```bash
# Vérification DNS
dig @172.18.100.53 git.homelab.local

# Test d'accès HTTP
curl -i http://git.homelab.local/
curl -i http://grafana.homelab.local/
curl -i http://vault.homelab.local/ui/
```

---

## 📁 Structure du projet

```text
.
├── clusters_definition/     # Fichiers de configuration Kind
├── docs/                    # Guides et documentation (ex: docs/fluxcd_guide.md)
├── flux/                    # Manifests et Kustomizations GitOps FluxCD
│   ├── clusters/            # Points d'entrée des clusters (kind-cluster-1)
│   ├── iaas/                # Manifests infrastructure (base et overlays)
│   │   ├── base/            # Bases pour gateway-api, cilium, external-dns
│   │   └── overlays/        # Overlays spécifiques (kind-cluster-1)
│   └── paas/                # Manifests applicatifs et plateforme
│       └── base/            # cert-manager, gitea, observability, radar, vault
├── mk/                      # Modules Makefile inclus (cilium, external-dns, vault, etc.)
├── scripts/                 # Scripts d'initialisation et utilitaires
├── flake.nix                # Environnement Nix reproducible
└── makefile                 # Makefile principal
```
