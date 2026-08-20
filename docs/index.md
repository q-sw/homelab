# 🚀 Portal de Documentation - HomeLab Kubernetes

Bienvenue sur le portail de documentation technique du **HomeLab Kubernetes Multi-Cluster**.

Ce site regroupe l'ensemble des guides d'architecture, des procédures de déploiement IaC (Infrastructure as Code)
et des modèles de sécurité mis en œuvre sur la plateforme.

---

## 📚 Sommaire de la Documentation

| Guide | Description | Fichier source |
| :--- | :--- | :--- |
| ⚡ **[Démarrage Rapide](quickstart.md)** | Guide d'initialisation, prérequis, commandes Makefile et URLs | [`quickstart.md`](quickstart.md) |
| 🏗️ **[Architecture & Design](homelab_design.md)** | Document de conception technique en 5 couches, topologie réseau et observabilité | [`homelab_design.md`](homelab_design.md) |
| 🔄 **[Arbre des Dépendances GitOps](architecture_dependencies.md)** | Ordre de réconciliation FluxCD (`dependsOn`) IaaS vs PaaS | [`architecture_dependencies.md`](architecture_dependencies.md) |
| 🛠️ **[Woodpecker CI](woodpecker_ci_guide.md)** | Configuration des pipelines CI/CD, plugins Kaniko/Buildx et registre Gitea | [`woodpecker_ci_guide.md`](woodpecker_ci_guide.md) |
| 🌐 **[Cilium ClusterMesh](cilium_clustermesh_guide.md)** | Interconnexion multi-cluster Cilium, gestion d'IPs et certificats TLS | [`cilium_clustermesh_guide.md`](cilium_clustermesh_guide.md) |
| 🔒 **[Vault Agent Injector](vault_injector_guide.md)** | Injection automatique de secrets dans les pods via HashiCorp Vault | [`vault_injector_guide.md`](vault_injector_guide.md) |
| ⚙️ **[Guide FluxCD](fluxcd_guide.md)** | Concepts et commandes de gestion GitOps FluxCD | [`fluxcd_guide.md`](fluxcd_guide.md) |

---

## 🛠️ Stack Technique Principale

```mermaid
flowchart TD
    subgraph IaaS ["Infrastructure & Network (IaaS)"]
        Kind["Kind Multi-Cluster"]
        Cilium["Cilium CNI + Gateway API"]
        ExternalDNS["ExternalDNS + CoreDNS"]
        Reloader["Stakater Reloader"]
    end

    subgraph PaaS ["Plateforme & Sécurité (PaaS)"]
        FluxCD["FluxCD GitOps"]
        Vault["HashiCorp Vault HA"]
        Kyverno["Kyverno Policy Engine"]
        Obs["Kube-Prometheus + Loki + Tempo"]
        Woodpecker["Woodpecker CI"]
        Gitea["Gitea Git Forge"]
    end

    PaaS --> IaaS
```

---

## 🔗 Liens Utiles

* **Dépôt Git Local :** [http://git.homelab.local](http://git.homelab.local)
* **Tableau de Bord Homer :** [http://homer.homelab.local](http://homer.homelab.local)
* **Visualiseur FluxCD Radar :** [http://radar.homelab.local](http://radar.homelab.local)
