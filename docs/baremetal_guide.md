# Guide de déploiement Bare-Metal (NixOS + k3s + Cilium + FluxCD)

Ce guide explique comment déployer le homelab sur un **serveur physique** sous **NixOS**,
durci via [`github:q-sw/system-hardening`](https://github.com/q-sw/system-hardening)
(`nixosModules.k8s-node`), provisionné en Day-0 par **`nixos-anywhere`** et maintenu
en Day-2 par **`Colmena`**.

---

## 1. Architecture du serveur physique

- **OS & Durcissement** : NixOS (`nixos-unstable`) + profil `hardening.nixosModules.k8s-node`
  (ANSSI BP-028 / CIS adapté Kubernetes/Cilium eBPF, `auditd`, AppArmor, SSH durci clé uniquement,
  `users.mutableUsers = false`, `sops-nix`).
- **Stockage (Disko GPT + LVM persistant, sans LUKS pour reboot autonome)** :
  - `/boot` (ESP, `vfat`, `1G`, `umask=0077`)
  - `/` (`40G`, `ext4`, `noatime`)
  - `/nix` (`60G`, `ext4`, `noatime,nodev`)
  - `/var/log` (`10G`, `ext4`, `nodev,nosuid,noexec`)
  - `/var/log/audit` (`5G`, `ext4`, `nodev,nosuid,noexec`)
  - `/var/lib/rancher` (`100%FREE`, `ext4`, `noatime,nodev` — état k3s et PVCs `local-path`)
- **Kubernetes** : `k3s` nu (`--flannel-backend=none`, `--disable-kube-proxy`, `--disable=traefik`,
  `--disable=servicelb`) afin que **Cilium** gère intégralement le CNI, le remplacement `kube-proxy`,
  les annonces L2 LAN et **Gateway API** (voir [ADR-0001](adr/0001-k3s-baremetal-nixos.md) pour la
  justification du choix `k3s` vs Kubernetes upstream).
- **Topologie réseau par défaut (à adapter à votre LAN)** :
  - Serveur physique : `192.168.1.50/24` (passerelle `192.168.1.1`)
  - Pool LoadBalancer Cilium L2 : `192.168.1.200` – `192.168.1.220` *(hors plage DHCP de la box)*
  - CoreDNS (`*.homelab.local`) : `192.168.1.202`
  - Pod CIDR : `10.10.0.0/16` / Service CIDR : `10.11.0.0/16`

---

## 2. Personnalisation avant installation

Ajuster les valeurs matérielles et LAN dans les fichiers suivants :

1. **`nixos/hosts/homelab-node-01/default.nix`** :
   - `sshAuthorizedKeys` : remplacer le placeholder par votre clé publique (`cat ~/.ssh/id_ed25519.pub`).
   - `disko.device` : disque cible (`/dev/nvme0n1` ou `/dev/sda`).
   - `base.networkInterface`, `base.ipv4Address`, `base.ipv4Gateway`, `base.cpuVendor` (`intel` ou `amd`).
   - `k3s.nodeIP` : même IPv4 que `base.ipv4Address` (sans masque `/24`).
2. **`flake.nix`** : `colmena.homelab-node-01.deployment.targetHost` (IP LAN du serveur).
3. **Overlays FluxCD bare-metal** (si votre LAN n'est pas `192.168.1.0/24`) :
   - `flux/iaas/overlays/baremetal/cilium/values.yaml` (`k8sServiceHost`)
   - `flux/iaas/overlays/baremetal/cilium/LBIPPool.yaml` (`start` / `stop`)
   - `flux/iaas/overlays/baremetal/external-dns/coredns-values-baremetal.yaml` (`io.cilium/lb-ipam-ips`)

Valider avant installation (aucun build requis) :

```bash
nix develop .#nixos
make server-lint
make server-eval
```

---

## 3. Installation Day-0 (`nixos-anywhere`)

- Démarrer le serveur physique sur l'ISO officiel **NixOS Minimal** et relever son IP DHCP temporaire
  (ex. `192.168.1.99`).
- Autoriser la connexion SSH root sur le live ISO (`passwd` ou dépôt de clé SSH dans
  `/root/.ssh/authorized_keys`).
- Lancer l'installation complète (partitionnement Disko + installation NixOS + reboot) depuis votre poste :

```bash
make server-install SERVER_INSTALL_TARGET=root@192.168.1.99
```

- Après redémarrage, vérifier l'accès SSH et l'état de `k3s` :

```bash
ssh qsw@192.168.1.50 "sudo systemctl status k3s"
```

---

## 4. Bootstrap Kubernetes & GitOps (Day-1)

- Récupérer le `kubeconfig` sur votre poste :

```bash
make server-kubeconfig
export KUBECONFIG=~/.kube/homelab-baremetal.yaml
kubectl get nodes
```

- Installer Gateway API + Cilium (CNI + L2 Announcements sur le LAN) :

```bash
make baremetal-cilium-init
```

- Configurer le split-DNS sur votre poste vers CoreDNS (`192.168.1.202` pour `~homelab.local`),
  puis lancer le bootstrap FluxCD pointant sur `flux/clusters/baremetal` :

```bash
make baremetal-flux-bootstrap
```

- Une fois Gitea et Woodpecker CI démarrés, créer l'application OAuth2 dans Gitea et mettre à jour
  `flux/paas/base/woodpecker/00_woodpecker-server-init-values.yaml` (voir le
  [Guide Woodpecker CI](woodpecker_ci_guide.md)).

---

## 5. Mises à jour système Day-2 (`Colmena`)

Pour déployer toute modification NixOS (noyau, paquets, `system-hardening`, k3s) sur un ou plusieurs
serveurs physiques :

```bash
make server-apply
# Ou sur tout le parc bare-metal :
colmena apply --on @baremetal
```
