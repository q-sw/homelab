# Homelab Local - Infrastructure Kubernetes (Kind, Cilium, ExternalDNS, Gitea)

Ce dépôt contient la configuration Infrastructure as Code (IaC) et les définitions de services pour un environnement de démonstration / Homelab local basé sur **Kubernetes (Kind)**.

---

## 🏗️ Architecture

```mermaid
flowchart TD
    subgraph Client ["Machine Hôte"]
        Host["Client Host<br/>DNS: 172.18.100.53"]
    end

    subgraph DNS_Stack ["Namespace: external-dns"]
        CoreDNS["CoreDNS<br/>IP LB: 172.18.100.53"]
        ETCD["etcd<br/>Stockage /skydns"]
        ExtDNS["ExternalDNS Controller"]
    end

    subgraph Gateway_Stack ["Cilium Gateway API"]
        Gateway["Cilium Gateway Envoy<br/>IP LB: 172.18.100.1"]
        HTTPRoutes["HTTPRoutes<br/>git.homelab.local / hubble.homelab.local"]
    end

    subgraph Apps ["Services Kubernetes"]
        GiteaService["gitea-http (port 3000)"]
        HubbleService["hubble-ui (port 80)"]
    end

    Host -->|"1. Requêtes DNS (*.homelab.local)"| CoreDNS
    CoreDNS -->|"2. Lecture plugins etcd"| ETCD
    Host -->|"3. Requetes HTTP"| Gateway
    Gateway -->|"Routing Hostname"| HTTPRoutes
    HTTPRoutes -->|"Trafic HTTP"| GiteaService
    HTTPRoutes -->|"Trafic HTTP"| HubbleService
    ExtDNS -->|"4. Synchro auto des enregistrements"| ETCD
```

### Composants principaux

* **Orchestration :** Kind (`cluster-home-1`)
* **CNI & Ingress / Gateway API :** [Cilium](https://cilium.io/)
  * Mode CNI autonome avec kube-proxy remplacé par Cilium.
  * **L2 Announcements & IPAM LoadBalancer :** Plage IP assignée `172.18.100.0/24`.
  * **Gateway API :** Controller Envoy gérant l'infrastucture d'Ingress via les CRD `Gateway` et `HTTPRoute`.
  * **Hubble UI :** Observabilité réseau et flux de données.
* **Gestion DNS Automatique :**
  * **ExternalDNS :** Détecte les hôtes définis dans les `HTTPRoute` et enregistre dynamiquement les entrées A dans `etcd`.
  * **etcd :** Base de données clé-valeur hébergeant les enregistrements DNS (`/skydns`).
  * **CoreDNS :** Serveur DNS exposé sur `172.18.100.53` résolvant la zone `*.homelab.local` via le plugin `etcd`.
* **Applications :**
  * **Gitea :** Service Forge Git accessible sur `http://git.homelab.local`.
  * **Hubble UI :** Interface d'observabilité accessible sur `http://hubble.homelab.local`.

---

## 🛠️ Prérequis

* [Nix](https://nixos.org/) avec le support des Flakes activé (optionnel mais recommandé).
* [Docker](https://www.docker.com/) en fonctionnement.
* Commandes système : `make`, `kind`, `kubectl`, `helm`.

Pour charger directement l'environnement de développement complet (Tools: `kubectl`, `helm`, `cilium-cli`, `cfssl`, `terraform`, etc.) :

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

### 2. Installation de Cilium & Gateway API

Installe Cilium avec les CRD Gateway API, active la gestion IPAM L2, et déploie le `Gateway` global ainsi que Hubble UI.

```bash
make cilium-init-cluster-1
```

### 3. Installation de la pile DNS (ExternalDNS + CoreDNS + etcd)

Déploie `etcd`, `CoreDNS` (sur IP fixe LB `172.18.100.53`) et `ExternalDNS` dans le namespace `external-dns`.

```bash
make external-dns-setup-cluster-1
```

### 4. Déploiement de Gitea

Déploie la chart Helm Gitea et configure le `HTTPRoute` pointant vers le service `gitea-http`.

```bash
make gitea-init-cluster-1
```

---

## 🌐 Configuration du résolveur DNS hôte

Pour pouvoir résoudre les domaines `*.homelab.local` directement depuis la machine hôte vers le serveur CoreDNS du cluster (`172.18.100.53`) :

### Via `systemd-resolved` (Linux Ubuntu / Debian)

Ajoutez une configuration DNS spécifique à `homelab.local` :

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
```

---

## 📁 Structure du projet

```text
.
├── clusters_definition/     # Fichiers de configuration Kind
├── init/
│   ├── cilium/              # Manifestes et valeurs Helm Cilium & Gateway API
│   ├── external-dns/        # Manifestes et valeurs Helm CoreDNS, ExternalDNS & etcd
│   └── gitea/               # Valeurs Helm Gitea et HTTPRoute
├── mk/                      # Modules Makefile inclus (cilium.mk, external-dns.mk, gitea.mk)
├── scripts/                 # Scripts d'initialisation (génération de certs TLS, etc.)
├── flake.nix                # Environnement Nix reproducible
└── makefile                 # Makefile principal
```
