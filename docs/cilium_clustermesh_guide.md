# Guide de Mise en Place : Cilium ClusterMesh sur Multi-Cluster Kind

Ce document détaille l'architecture, la configuration, la gestion des adresses IP et le déploiement
pas à pas de **Cilium ClusterMesh** entre plusieurs clusters Kubernetes Kind.

---

## 🏗️ 1. Architecture & Prérequis Obligatoires

Pour interconnecter deux ou plusieurs clusters Kubernetes via Cilium ClusterMesh, les règles suivantes
**doivent être impérativement respectées** :

| Élément | Cluster 1 (`kind-cluster-home-1`) | Cluster 2 (`kind-cluster-home-2`) | Exigence |
| :--- | :--- | :--- | :--- |
| **Nom du Cluster** | `cluster-home-1` | `cluster-home-2` | Noms distincts et uniques |
| **Cluster ID** | `1` | `2` | Identifiant numérique unique (1-255) |
| **Pod CIDR Pool** | `10.1.0.0/16` | `10.2.0.0/16` | **Aucun chevauchement d'IP Pods** |
| **IPAM LoadBalancer** | `172.18.100.0/24` | `172.18.200.0/24` | Pools d'adresses virtuelles distinctes |
| **NodePort ClusterMesh** | `32379` | `32379` | Port NodePort exposé sur l'API Server Mesh |

---

## 📌 2. Gestion des Adresses IP des Nœuds Kind

### ⚠️ Point d'Attention Majeur : Vérification des IPs des Nœuds

Par défaut, Kind rattache les nœuds conteneurs au réseau Docker bridge `172.18.0.0/16`. Lors de la création
des clusters, Docker attribue des adresses IP dynamiques aux conteneurs Kind.

**Avant d'appliquer la configuration ClusterMesh (`01_clustermesh-values.yaml`), vous devez vérifier
les adresses IP réelles de vos nœuds :**

```bash
# Récupérer l'IP du nœud Control-Plane du Cluster 1
kubectl get nodes -o wide --context kind-cluster-home-1

# Récupérer l'IP du nœud Control-Plane du Cluster 2
kubectl get nodes -o wide --context kind-cluster-home-2
```

### 💡 Est-il possible de fixer les adresses IP des nœuds Kind ?

**Oui, absolument !** Il existe deux approches pour garantir des adresses IP stables et prévisibles :

#### Approche A : Utilisation des adresses IP LoadBalancer Cilium (Recommandé)

Au lieu de cibler les adresses IP dynamiques des nœuds Kind (`172.18.0.x`), vous pouvez configurer ClusterMesh
pour utiliser les adresses **LoadBalancer d'Ingress Cilium** (`172.18.100.1` pour C1 et `172.18.200.1` pour C2).
Ces adresses IP sont statiques et définies de manière déclarative dans le manifeste `LBIPPool.yaml`.

#### Approche B : Sous-réseaux Docker personnalisés pour Kind

Vous pouvez spécifier des variables d'environnement réseau Docker avant la création des clusters Kind pour forcer
des plages réseau distinctes :

```bash
# Réseau Docker dédié au Cluster 1
KIND_EXPERIMENTAL_DOCKER_NETWORK=kind-net-1 kind create cluster --config ./clusters_definition/kind-cluster-1.yaml

# Réseau Docker dédié au Cluster 2
KIND_EXPERIMENTAL_DOCKER_NETWORK=kind-net-2 kind create cluster --config ./clusters_definition/kind-cluster-2.yaml
```

---

## ⚙️ 3. Configuration Helm ClusterMesh

Le fichier `01_clustermesh-values.yaml` doit configurer la liste des clusters (`clusters`) sous forme de
**liste YAML `[]`** et inclure les domaines SANs dans le certificat TLS du serveur :

```yaml
clustermesh:
  useAPIServer: true
  config:
    enabled: true
    domain: clustermesh.internal
    clusters:
      - name: cluster-home-1
        address: 172.18.0.2
        port: 32379
        ips:
          - 172.18.0.2
      - name: cluster-home-2
        address: 172.18.0.7
        port: 32379
        ips:
          - 172.18.0.7
  apiserver:
    kvstoremesh:
      enable: true
    replicas: 1
    service:
      type: NodePort
      nodePort: 32379
    tls:
      authMode: cluster
      auto:
        method: cronJob
      server:
        extraDnsNames:
          - "*.homelab.local"
          - "*.clustermesh.internal"
          - "cluster-home-1.clustermesh.internal"
          - "cluster-home-2.clustermesh.internal"
  mcsapi:
    enabled: false
    corednsAutoConfigure:
      enabled: true
```

> [!IMPORTANT]
> L'ajout de `"*.clustermesh.internal"` dans `extraDnsNames` est obligatoire pour éviter l'erreur de validation
> TLS de l'API Server ClusterMesh (`x509: certificate is valid for ..., not cluster-home-2.clustermesh.internal`).

---

## 🚀 4. Procédure de Déploiement & Interconnexion

### Étape 4.1 : Initialisation de Cilium sur les deux clusters

```bash
# Cluster 1
make cilium-init CLUSTER=1

# Cluster 2
make cilium-init CLUSTER=2
```

### Étape 4.2 : Activation de ClusterMesh

```bash
# Appliquer les values ClusterMesh sur Cluster 1 (via FluxCD ou Helm)
make cilium-clustermesh-enable CLUSTER=1

# Appliquer les values ClusterMesh sur Cluster 2
make cilium-clustermesh-enable CLUSTER=2
```

### Étape 4.3 : Échange des secrets et interconnexion bidirectionnelle

Exécutez la commande d'interconnexion CLI Cilium en spécifiant le nom de la release Helm `kube-system-cilium` :

```bash
cilium clustermesh connect \
  --context kind-cluster-home-1 \
  --destination-context kind-cluster-home-2 \
  --helm-release-name kube-system-cilium
```

Ou via le `Makefile` :

```bash
make clustermesh-connect CLUSTER_A=1 CLUSTER_B=2
```

### Étape 4.4 : Redémarrage des API Servers ClusterMesh

Pour recharger les nouveaux certificats TLS et les secrets d'accès échangés :

```bash
kubectl rollout restart deploy/clustermesh-apiserver -n kube-system --context kind-cluster-home-1
kubectl rollout restart deploy/clustermesh-apiserver -n kube-system --context kind-cluster-home-2
```

---

## 🔍 5. Vérification & Diagnostic

### 5.1 Vérification de l'état du Mesh

```bash
cilium clustermesh status --context kind-cluster-home-1
```

**Résultat attendu (100% Connecté) :**

```text
✅ Service "clustermesh-apiserver" of type "NodePort" found
✅ Deployment clustermesh-apiserver is ready
ℹ️  KVStoreMesh is enabled

✅ All 3 nodes are connected to all clusters [min:1 / avg:1.0 / max:1]
✅ All 1 KVStoreMesh replicas are connected to all clusters [min:1 / avg:1.0 / max:1]

🔌 Cluster Connections:
  - cluster-home-2: 3/3 configured, 3/3 connected - KVStoreMesh: 1/1 configured, 1/1 connected
```

### 5.2 Outil de diagnostic kvstoremesh

En cas de problème de connectivité réseau ou TLS :

```bash
kubectl exec -n kube-system deploy/clustermesh-apiserver --context kind-cluster-home-1 -c kvstoremesh \
  -- /usr/bin/clustermesh-apiserver kvstoremesh-dbg troubleshoot cluster-home-2
```
