# Guide d'utilisation : Vault Agent Injector sur Kubernetes

Ce document explique comment utiliser **Vault Agent Injector** pour injecter dynamiquement
des secrets dans vos pods Kubernetes sans inclure de SDK Vault dans vos applications.

---

## 🏗️ Architecture et Fonctionnement

Le **Vault Agent Injector** repose sur un **Mutating Admission Webhook** Kubernetes :

1. L'application déploie un Pod portant des annotations spécifiques (`vault.hashicorp.com/...`).
2. Le Webhook d'injection intercepte la création du Pod.
3. Il injecte un conteneur d'initialisation (`initContainer`) ou un conteneur sidecar (`vault-agent`).
4. Le conteneur `vault-agent` s'authentifie auprès de Vault via l'**authentification Kubernetes**,
   récupère les secrets configurés, et les écrit dans un volume partagé en mémoire (`tmpfs`) situé sur `/vault/secrets/`.
5. Votre application lit les secrets sous forme de fichiers locaux dans `/vault/secrets/`.

```mermaid
sequenceDiagram
    autonumber
    participant K8s as Kubernetes API
    participant Webhook as Vault Injector Webhook
    participant Pod as App Pod (/vault/secrets)
    participant Vault as HashiCorp Vault

    K8s->>Webhook: Création Pod (Annotations Vault)
    Webhook-->>K8s: Injection Sidecar Vault Agent + Volume tmpfs
    Pod->>Vault: 1. Auth Kubernetes (Token SA)
    Vault-->>Pod: 2. Token Vault émis
    Pod->>Vault: 3. Lecture Secret (secret/data/myapp)
    Vault-->>Pod: 4. Données du Secret
    Pod->>Pod: 5. Écriture dans /vault/secrets/config.json
```

---

## ⚙️ 1. Configuration Initiale de Vault (Auth Kubernetes & Rôles)

Avant d'injecter des secrets dans un pod, vous devez activer la méthode d'authentification
Kubernetes et créer une politique d'accès.

### Étape 1.1 : Connexion au pod Vault

```bash
kubectl exec -it -n vault vault-0 -- sh
```

### Étape 1.2 : Activation et configuration de l'auth Kubernetes

```bash
# 1. Activation de la méthode d'authentification Kubernetes
vault auth enable kubernetes

# 2. Configuration de l'authentification auprès de l'API Server Kubernetes
vault write auth/kubernetes/config \
    kubernetes_host="https://kubernetes.default.svc:443"
```

### Étape 1.3 : Création d'une Politique de sécurité (Policy)

Créez une politique autorisant la lecture seule sur le chemin `secret/data/myapp/*` :

```bash
vault policy write myapp-policy - <<EOF
path "secret/data/myapp/*" {
  capabilities = ["read"]
}
EOF
```

### Étape 1.4 : Enregistrement d'un Secret de démonstration

```bash
vault kv put secret/myapp/database \
    username="db_user_homelab" \
    password="SuperSecretPassword123!" \
    host="postgres.homelab.local" \
    port="5432"
```

### Étape 1.5 : Association du Rôle Vault au ServiceAccount Kubernetes

Associez la politique `myapp-policy` au `ServiceAccount` Kubernetes nommé `myapp-sa`
dans le namespace `default` :

```bash
vault write auth/kubernetes/role/myapp-role \
    bound_service_account_namespaces="default" \
    bound_service_account_names="myapp-sa" \
    policies="myapp-policy" \
    ttl=1h
```

---

## 🚀 2. Injection de Secrets dans un Pod Kubernetes

### Exemple 1 : Injection de Secret par défaut (Format JSON)

Création du `ServiceAccount` et d'un `Deployment` d'application :

```yaml
---
apiVersion: v1
kind: ServiceAccount
metadata:
  name: myapp-sa
  namespace: default
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
  namespace: default
spec:
  replicas: 1
  selector:
    matchLabels:
      app: myapp
  template:
    metadata:
      labels:
        app: myapp
      annotations:
        # Activer l'injector Vault Agent
        vault.hashicorp.com/agent-inject: "true"
        # Rôle Vault configuré à l'étape 1.5
        vault.hashicorp.com/role: "myapp-role"
        # Chemin du secret dans Vault
        vault.hashicorp.com/agent-inject-secret-database.json: "secret/data/myapp/database"
    spec:
      serviceAccountName: myapp-sa
      containers:
        - name: app
          image: alpine:latest
          command: ["/bin/sh", "-c"]
          args:
            - |
              echo "Lecture du secret injecté par Vault :"
              cat /vault/secrets/database.json
              sleep 3600
```

Le fichier `/vault/secrets/database.json` contiendra automatiquement :

```json
{
  "request_id": "...",
  "lease_id": "",
  "renewable": false,
  "lease_duration": 0,
  "data": {
    "data": {
      "host": "postgres.homelab.local",
      "password": "SuperSecretPassword123!",
      "port": "5432",
      "username": "db_user_homelab"
    }
  }
}
```

---

### Exemple 2 : Formattage personnalisé (Variables d'environnement / Fichier `.env`)

Utilisez l'annotation `agent-inject-template` pour structurer le fichier sous forme de variables propres :

```yaml
annotations:
  vault.hashicorp.com/agent-inject: "true"
  vault.hashicorp.com/role: "myapp-role"
  vault.hashicorp.com/agent-inject-secret-db.env: "secret/data/myapp/database"
  vault.hashicorp.com/agent-inject-template-db.env: |
    {{- with secret "secret/data/myapp/database" -}}
    export DB_HOST="{{ .Data.data.host }}"
    export DB_PORT="{{ .Data.data.port }}"
    export DB_USER="{{ .Data.data.username }}"
    export DB_PASSWORD="{{ .Data.data.password }}"
    {{- end -}}
```

Le fichier `/vault/secrets/db.env` sera directement consommable via `source /vault/secrets/db.env` :

```bash
export DB_HOST="postgres.homelab.local"
export DB_PORT="5432"
export DB_USER="db_user_homelab"
export DB_PASSWORD="SuperSecretPassword123!"
```

---

## 💻 3. Consommation dans votre Code Applicatif (Go / Python)

L'avantage majeur de Vault Agent Injector est que votre application **n'a besoin d'aucune dépendance SDK Vault**.
Elle lit simplement un fichier local.

### Exemple en Go (GoLang)

```go
package main

import (
    "fmt"
    "os"
    "strings"
)

func main() {
    // Read secret injected at /vault/secrets/db.env
    content, err := os.ReadFile("/vault/secrets/db.env")
    if err != nil {
        fmt.Printf("Error reading Vault secrets file: %v\n", err)
        return
    }

    lines := strings.Split(string(content), "\n")
    for _, line := range lines {
        fmt.Println("Config loaded:", line)
    }
}
```

### Exemple en Python

```python
from pathlib import Path

secrets_file = Path("/vault/secrets/db.env")

if secrets_file.exists():
    with open(secrets_file, "r") as f:
        for line in f:
            print(f"Loaded config: {line.strip()}")
else:
    print("Vault secret file not found.")
```

---

## 🔍 Annotations Courantes et Utiles

| Annotation | Description | Valeur par défaut |
| :--- | :--- | :--- |
| `vault.hashicorp.com/agent-inject` | Active l'injection pour ce Pod | `"true"` |
| `vault.hashicorp.com/role` | Rôle d'authentification Vault Kubernetes | Obligatoire |
| `vault.hashicorp.com/agent-inject-secret-<filename>` | Chemin du secret dans Vault à injecter sous `/vault/secrets/<filename>` | - |
| `vault.hashicorp.com/agent-inject-template-<filename>` | Modèle Consul Template personnalisé pour le fichier | - |
| `vault.hashicorp.com/agent-pre-populate-only` | Exécute l'injection une seule fois au boot (`initContainer`) | `"false"` |
| `vault.hashicorp.com/preserve-secret-case` | Préserve la casse originale des clés du secret | `"false"` |
