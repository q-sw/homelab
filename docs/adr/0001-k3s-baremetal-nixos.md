# ADR-0001 : Choix de k3s (nu) sur NixOS pour le déploiement bare-metal

- **Statut** : Accepté
- **Date** : 2026-12-28
- **Périmètre** : Couche 0 (Kubernetes bare-metal) sur serveur physique NixOS (`nixos/modules/k3s-cilium/`)

---

## Contexte

Pour déployer le homelab (jusqu'ici exécuté sur Kind/Docker) sur un serveur physique dédié sous
NixOS durci (`github:q-sw/system-hardening`, profil `k8s-node`), nous devons choisir la distribution
et le mode d'orchestration Kubernetes assurant :

- une compatibilité totale avec la stack existante (**Cilium** en remplacement de `kube-proxy`,
  L2 Announcements, **Gateway API**, **FluxCD**, Vault HA, Observability, Gitea, Woodpecker, Kyverno) ;
- une gestion déclarative et reproductible via NixOS (`nixos-anywhere` en Day-0, `Colmena` en Day-2) ;
- une empreinte mémoire maîtrisée sur un serveur physique unique hébergeant l'ensemble du PaaS.

---

## Options évaluées

### Option 1 : `k3s` nu via le module officiel NixOS `services.k3s` *(Retenue)*

`k3s` est déployé avec `--flannel-backend=none`, `--disable-network-policy`, `--disable-kube-proxy`,
`--disable=traefik` et `--disable=servicelb`, afin de déléguer toute la couche réseau et ingress
à **Cilium + FluxCD**.

- **Avantages** :
  - **100 % déclaratif NixOS/Colmena** : le module `services.k3s` gère en un seul service systemd
    l'ensemble du control-plane (`apiserver`, `controller-manager`, `scheduler`, `kubelet`, `containerd`,
    `etcd` embarqué), la rotation des certificats et les montées de version atomiques.
  - **Certifié CNCF** : API et comportement 100 % conformes Kubernetes une fois les composants
    embarqués désactivés.
  - **Empreinte réduite** : consommation RAM du control-plane nettement inférieure (~500 Mo),
    préservant les ressources pour la stack Observability + Vault + Forge sur un seul nœud.
  - **Stockage prêt à l'emploi** : `local-path-provisioner` inclus par défaut sur `/var/lib/rancher`.
- **Inconvénients** :
  - Dépendance au packaging Rancher/k3s (flags centralisés dans un binaire unique).
  - Moins représentatif d'un bootstrap `kubeadm` classique pour des exercices purement CKA / ANSSI
    avancés (PKI externe, `EncryptionConfiguration` sur mesure, Kata Containers).

### Option 2 : Kubernetes upstream via `kubeadm` + `containerd`

- **Avantages** :
  - 100 % fidèle à une architecture de production classique / ANSSI (contrôle fin des flags
    `kube-apiserver`, `audit-policy.yaml`, chiffrement etcd, PKI maîtrisée, zéro binaire Rancher).
- **Inconvénients** :
  - Bootstrap (`kubeadm init`) et mises à jour (`kubeadm upgrade`) impératifs hors modèle déclaratif
    NixOS/Colmena.
  - Empreinte mémoire supérieure et nécessité de déployer séparément un `StorageClass` provisioner.

### Option 3 : Module natif NixOS `services.kubernetes`

- **Avantages** :
  - Déclaratif NixOS et basé sur les binaires Kubernetes upstream.
- **Inconvénients** :
  - Module NixOS historiquement plus fragile et moins largement testé en mode Cilium sans
    `kube-proxy` (PKI `cfssl` spécifique NixOS, maintenance plus lourde).

---

## Décision

Nous retenons **l'Option 1 (`k3s` nu via `services.k3s`)** pour le serveur physique du homelab.

Cette approche maximise la reproductibilité déclarative (installation Day-0 via `nixos-anywhere`
et maintenance Day-2 via `Colmena`), garantit une compatibilité directe avec les manifests FluxCD
et Cilium existants, et optimise l'usage mémoire sur une machine physique unique.

---

## Conséquences & Critères de réversibilité

- Les composants réseau/ingress embarqués de k3s restent strictement désactivés pour éviter tout
  conflit avec **Cilium** et **Gateway API**.
- L'isolation dans un module NixOS dédié (`nixos/modules/k3s-cilium/`) découple la couche Kubernetes
  du socle OS (`base`), du stockage (`disko`) et des overlays FluxCD (`flux/clusters/baremetal/`).
- **Critère de révision** : si le homelab évolue vers un banc de conformité Kubernetes ANSSI strict
  (audit fin `kube-apiserver`, chiffrement etcd personnalisé, Kata Containers), le module
  `k3s-cilium` pourra être remplacé par un module `kubeadm` + `containerd` sans impacter les couches
  `base`, `disko` ni `flux/`.
