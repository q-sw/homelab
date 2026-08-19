# Guide de Démarrage Rapide (Quickstart Guide) - Homelab Kubernetes

Ce guide explique étape par étape comment déployer et utiliser la plateforme **Homelab Kubernetes**
en mode mono-cluster ou multi-cluster.

---

## 📋 1. Prérequis

Assurez-vous de disposer des éléments suivants sur votre machine hôte Linux :

* **Nix (avec support Flakes)** *OU* la suite d'outils CLI suivante : `docker`, `kind`, `kubectl`, `helm`, `flux`, `cilium`.
* **Réseau Docker :** Un accès root/sudo à Docker avec le sous-réseau bridge `172.18.0.0/16`.

### Activation de l'environnement Nix (Recommandé)

```bash
# Entre dans le shell Nix reproductible contenant tous les CLI requis
nix develop
```

---

## 🚀 2. Démarrage Mono-Cluster (Cluster 1 - Déploiement Complet)

Le déploiement s'effectue en **5 commandes simples** via le `Makefile` paramétrable.

### Étape 2.1 : Création du cluster Kind

```bash
make create-cluster
# Ou de manière explicite : make create-cluster-1
```

### Étape 2.2 : Initialisation du CNI Cilium & Gateway API Envoy

```bash
make cilium-init
# Installe les CRDs Gateway API, génère les certificats Cilium et déploie le CNI (IPAM L2)
```

### Étape 2.3 : Déploiement de la pile DNS locale (CoreDNS + ExternalDNS + etcd)

```bash
make external-dns-setup
# Déploie etcd, CoreDNS (IP LoadBalancer: 172.18.100.53) et ExternalDNS
```

### Étape 2.4 : Initialisation de la forge Git locale (Gitea)

```bash
make gitea-init
# Déploie Gitea et expose le domaine git.homelab.local
```

### Étape 2.5 : Synchronisation du code & Bootstrap GitOps FluxCD

```bash
# 1. Pousse le code local vers le dépôt Gitea
make sync-repo

# 2. Bootstrap FluxCD pour démarrer l'auto-réconciliation
make flux-bootstrap
```

---

## 🌐 3. Démarrage Multi-Cluster & Cilium ClusterMesh (Optionnel)

Pour tester des scénarios **Multi-Cluster**, de la réplication ou de l'interconnexion réseau Cilium ClusterMesh :

### Étape 3.1 : Déploiement d'un second cluster (Cluster 2)

```bash
# Création du cluster 2
make create-cluster CLUSTER=2

# Initialisation du réseau Cilium sur le cluster 2
make cilium-init CLUSTER=2
```

### Étape 3.2 : Interconnexion des clusters avec Cilium ClusterMesh

```bash
# Activer ClusterMesh sur le cluster 1 et le cluster 2
make clustermesh-enable CLUSTER=1
make clustermesh-enable CLUSTER=2

# Interconnecter les deux clusters
make clustermesh-connect CLUSTER_A=1 CLUSTER_B=2

# Vérifier l'état de l'interconnexion
make clustermesh-status CLUSTER=1
```

---

## 🖥️ 4. Accès aux Services et Interfaces Web

Une fois le bootstrap terminé, tous les services sont immédiatement accessibles via leur domaine DNS `*.homelab.local` :

| Service | URL d'accès | Description | Identifiants par défaut |
| :--- | :--- | :--- | :--- |
| **Homer** | `http://homer.homelab.local` | **Portail unifié (Landing Page)** | Accès libre |
| **Gitea** | `http://git.homelab.local` | Forge Git locale | `gitea_admin` / `gitea_admin` |
| **Vault UI** | `http://vault.homelab.local/ui/` | Gestion des secrets (Unsealed auto) | Token d'init (dans Secret K8s) |
| **Grafana** | `http://grafana.homelab.local` | Dashboards Métriques / Logs / Traces | `admin` / `prom-operator` |
| **Prometheus** | `http://prometheus.homelab.local` | Console de requêtes PromQL | Accès libre |
| **Radar UI** | `http://radar.homelab.local` | Graphe de réconciliation FluxCD | Accès libre |
| **Hubble UI** | `http://hubble.homelab.local` | Cartographie réseau Cilium CNI | Accès libre |
| **Woodpecker CI** | `http://woodpecker.homelab.local` | Moteur d'intégration continue (CI) | OAuth2 Gitea |

---

## 🛠️ 5. Récapitulatif des Commandes Utiles (`make help`)

Pour afficher toutes les cibles disponibles dans le terminal :

```bash
make help
```

### Exemples de commandes courantes

```bash
# Vérifier l'état de réconciliation GitOps
flux get helmreleases -A

# Réconcilier manuellement une application
flux reconcile kustomization vault -n flux-system

# Supprimer un cluster
make delete-cluster CLUSTER=1
```
