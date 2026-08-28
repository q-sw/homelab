# Guide FluxCD : Validation, Inspection & Gestion OpenTofu/Terraform

Ce document récapitule les commandes et méthodes essentielles pour valider vos
configurations GitOps FluxCD localement, inspecter les ressources du cluster et orchestrer
du code **OpenTofu / Terraform** de façon 100% déclarative.

---

## 1. 🔍 Validation locale des configurations (Pré-commit)

Avant de pousser des modifications vers le dépôt Git, exécutez ces étapes
de vérification pour garantir que Flux pourra réconcilier les manifests sans erreur.

### A. Rendu et validation avec Kustomize (`kubectl kustomize`)

Pour valider les répertoires `base` et `overlays` Kustomize :

```bash
# Valider la base Kustomize
kubectl kustomize flux/iaas/base/gateway-api

# Valider un overlay de cluster
kubectl kustomize flux/iaas/overlays/kind-cluster-1/cilium
```

### B. Compilation et simulation de réconciliation Flux (`flux build`)

Simule le rendu que le contrôleur Flux (`kustomize-controller`) effectuera sur
le cluster et vérifie la cohérence des objets `Kustomization` Flux :

```bash
flux build kustomization flux-system --path ./flux/clusters/kind-cluster-1
```

### C. Validation de schéma Kubernetes (`kubectl dry-run`)

Vérifie la conformité des manifests par rapport aux CRD et à l'API Server :

```bash
# Validation locale (Dry-run client)
kubectl apply --dry-run=client -f flux/clusters/kind-cluster-1/iaas.yaml

# Validation avancée auprès de l'API Server réel (Dry-run serveur)
kubectl apply --dry-run=server -f flux/clusters/kind-cluster-1/iaas.yaml
```

---

## 2. 🌳 Inspection des ressources contrôlées par FluxCD

### A. Via la CLI Flux (`flux`)

```bash
# Vue d'ensemble du statut de toutes les ressources (Git, Helm, Kustomizations)
flux get all -A

# Arborescence complète de tous les objets déclinés par une Kustomization
flux tree kustomization cilium -n flux-system
flux tree kustomization gateway-api -n flux-system
flux tree kustomization radar -n flux-system
flux tree kustomization flux-system -n flux-system

# Statut détaillé par type de ressource
flux get kustomizations -A
flux get helmreleases -A
flux get sources all -A
```

### B. Via `kubectl` et les labels de suivi Flux

Flux étiquette automatiquement chaque ressource générée avec des labels de suivi.

```bash
# Lister l'inventaire des objets gérés par la Kustomization "cilium"
kubectl get kustomization -n flux-system cilium \
  -o jsonpath='{.status.inventory.entries}' | jq .

# Filtrer les ressources de cluster générées par une Kustomization Flux
kubectl get all,cm,secret,crd -A -l kustomize.toolkit.fluxcd.io/name=cilium

# Filtrer les ressources générées par une HelmRelease Flux
kubectl get all,cm,secret -A -l helm.toolkit.fluxcd.io/name=cilium
```

---

## 3. 🛠️ Commandes utiles de dépannage

```bash
# Forcer une synchronisation immédiate depuis le dépôt Git
flux reconcile kustomization flux-system --with-source

# Suivre les logs de tous les contrôleurs Flux en temps réel
flux logs --all-namespaces --follow
```

---

## 4. 🏗️ Orchestration OpenTofu / Terraform avec Tofu-Controller

FluxCD s'interface avec **Tofu-Controller** (`infra.contrib.fluxcd.io/v1alpha2`) pour réconcilier
du code Infrastructure as Code (HCL) directement au sein du cluster.

### A. Fonctionnalités Clés

* **Approbation Automatique (`approvePlan: auto`) :** Tofu-Controller exécute automatiquement les étapes
  `tofu plan` et `tofu apply` sur les fichiers `.tf` d'un dossier Git (`path: ./terraform/vault`).
* **Détection & Correction de Dérive (Drift Detection & Auto-Heal) :** Le contrôleur effectue des plans
  périodiques (ex: `interval: 10m`) pour comparer l'état réel avec le code Git et corriger automatiquement tout écart.
* **Injection de Secrets (`varsFrom`) :** Transmet des clés de Secrets Kubernetes (ex: `root_token` depuis
  `vault-unseal-keys`) directement en variables OpenTofu (`varsKeys`).
* **Export d'Outputs (`writeOutputsToSecret`) :** Génère un Secret Kubernetes contenant toutes les valeurs
  exportées (`output`) par le module OpenTofu.

### B. Exemple de Déclaration (`kind: Terraform`)

```yaml
apiVersion: infra.contrib.fluxcd.io/v1alpha2
kind: Terraform
metadata:
  name: vault-config
  namespace: flux-system
spec:
  interval: 10m
  approvePlan: auto
  path: ./terraform/vault
  sourceRef:
    kind: GitRepository
    name: flux-system
  vars:
    - name: vault_address
      value: "http://vault.vault.svc.cluster.local:8200"
  varsFrom:
    - kind: Secret
      name: vault-unseal-keys
      varsKeys:
        - root_token
  writeOutputsToSecret:
    name: vault-config-outputs
```

### C. Commandes d'Inspection et Réconciliation Manuel

```bash
# Statut des ressources Terraform et des plans en cours
kubectl get terraform -n flux-system
kubectl describe terraform vault-config -n flux-system

# Forcer une détection de dérive et une réconciliation immédiate
kubectl annotate terraform vault-config -n flux-system reconcile.fluxcd.io/requestedAt=$(date +%s) --overwrite

# Inspecter le secret d'outputs généré par OpenTofu
kubectl get secret vault-config-outputs -n flux-system -o jsonpath='{.data}' | jq .
```

## Ref

- [https://flux-iac.github.io/tofu-controller/](https://flux-iac.github.io/tofu-controller/)