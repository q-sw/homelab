# 🛠️ Guide de Configuration & Utilisation - Woodpecker CI

Document de référence pour le déploiement, la configuration des pipelines et l'utilisation du moteur
d'intégration continue **Woodpecker CI** connecté à la forge locale **Gitea**.

---

## 🎯 1. Présentation & Architecture

**Woodpecker CI** est une solution d'intégration continue (CI) conteneurisée, légère et hautement performante.

Dans l'architecture du Homelab, Woodpecker est déployé de façon totalement découplée :

* **Woodpecker Server (`woodpecker-server`) :** Gère l'interface Web UI, l'authentification OAuth2 Gitea,
  la planification des workflows et la distribution des tâches. Accès via [http://woodpecker.homelab.local](http://woodpecker.homelab.local).
* **Woodpecker Agents (`woodpecker-agent`) :** Exécutent les pipelines de build de façon native au sein du
  cluster Kubernetes via le driver backend Kubernetes.

```mermaid
flowchart LR
    subgraph Forge ["Forge Git Locale"]
        Gitea["Gitea<br/>git.homelab.local"]
        Registry["Gitea Container Registry<br/>git.homelab.local/gitea_admin/*"]
    end

    subgraph CI ["Woodpecker CI Stack"]
        Server["Woodpecker Server<br/>woodpecker.homelab.local"]
        Agent["Woodpecker Agents<br/>(Backend K8s Driver)"]
    end

    Gitea -->|Webhook Push / OAuth2| Server
    Server -->|gRPC 9000| Agent
    Agent -->|Build & Push Image| Registry
```

---

## 🔌 2. Catalogue des Plugins Woodpecker

Woodpecker s'appuie sur une architecture extensible basée sur des conteneurs isolés (plugins).

👉 **[Consulter le Catalogue Officiel des Plugins Woodpecker CI](https://woodpecker-ci.org/plugins)**

### Plugins Principaux Utilisés dans la Plateforme

| Plugin | Image Docker | Usage |
| :--- | :--- | :--- |
| **Kaniko** | `plugins/kaniko` | Build d'images Docker natif Kubernetes sans daemon Docker |
| **Docker Buildx** | `woodpeckerci/plugin-docker-buildx:insecure` | Build multi-stage et multi-architecture via BuildKit |
| **Git Clone** | `woodpeckerci/plugin-git` | Étape automatique de clonage du dépôt |

---

## ⚙️ 3. Structure d'un Pipeline (`.woodpecker/*.yaml`)

Les pipelines sont définis en YAML déclaratif sous le dossier `.woodpecker/` à la racine du dépôt.

### Exemple : Build de la Documentation MkDocs (`.woodpecker/docs.yaml`)

```yaml
when:
  path:
    include:
      - docs/**/*
      - Dockerfile
  branch: main
  event:
    - push
    - manual

steps:
  build-docs-image:
    image: plugins/kaniko
    settings:
      registry: http://git.homelab.local
      repo: git.homelab.local/gitea_admin/home-lab/docs
      tags:
        - latest
        - ${CI_COMMIT_SHA:0:8}
      insecure: true
      snapshot_mode: redo
      ignore_paths:
        - /product_uuid
        - /sys
        - /proc
        - /dev
      username: gitea_admin
      password:
        from_secret: gitea_password
```

---

## 🔑 4. Authentification & Secrets Gitea Packages

Pour permettre à Woodpecker de pousser des images conteneurs vers le registre d'images **Gitea Packages** :

1. **Créer un Jetón d'Accès Personnel (PAT) dans Gitea :**
   * Connectez-vous sur [http://git.homelab.local](http://git.homelab.local).
   * Allez dans **Paramètres** $\rightarrow$ **Applications** $\rightarrow$ **Générer un jeton**.
   * Cochez les portées **`package:write`** et **`repository:write`**.
2. **Enregistrer le Secret dans Woodpecker CI :**
   * Connectez-vous sur [http://woodpecker.homelab.local](http://woodpecker.homelab.local).
   * Allez dans **Repository Settings** $\rightarrow$ **Secrets**.
   * Ajoutez le secret `gitea_password` contenant la valeur de votre jeton PAT Gitea.

---

## 🔒 5. Configuration des Plugins Privilégiés dans le Cluster

Certains plugins nécessitent d'être explicitement autorisés au niveau du serveur Woodpecker.
Dans `flux/paas/base/woodpecker/00_woodpecker-server-init-values.yaml` :

```yaml
server:
  env:
    WOODPECKER_PLUGINS_PRIVILEGED: "woodpeckerci/plugin-docker-buildx:insecure,woodpeckerci/plugin-docker-buildx,plugins/docker"
```

---

## 🛠️ 6. Guide de Dépannage (Troubleshooting)

### 1. Erreur `insufficient_scope: authorization failed`

* **Cause :** Le jeton d'accès n'a pas les droits d'écriture sur les paquets/registre Gitea.
* **Solution :** Régénérez un jeton Gitea avec la portée **`package:write`** et mettez à jour le secret
  `gitea_password` dans Woodpecker.

### 2. Erreur `formerly privileged plugin is no longer privileged`

* **Cause :** Le plugin nécessite des accès sécurisés non activés par défaut sur le serveur.
* **Solution :** Ajoutez l'image du plugin dans la variable `WOODPECKER_PLUGINS_PRIVILEGED` du serveur Woodpecker.

### 3. Erreur `unlinkat //product_uuid: device or resource busy` (Kaniko)

* **Cause :** Tentative de suppression des répertoires virtuels du noyau Linux lors du snapshot multi-stage.
* **Solution :** Activez `snapshot_mode: redo` et déclarez `ignore_paths: [/product_uuid, /sys, /proc, /dev]`.
