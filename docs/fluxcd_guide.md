# Guide FluxCD : Validation Pré-commit & Inspection des Ressources

Ce document récapitule les commandes et méthodes essentielles pour valider vos
configurations GitOps FluxCD localement avant de commiter, ainsi que les outils
d'inspection des ressources en cluster.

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
