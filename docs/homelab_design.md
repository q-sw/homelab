# Document de Design (Architecture & Design Document) - Homelab Local Kubernetes

Document d'architecture technique détaillant la conception, les choix technologiques, la topologie réseau,
le modèle de sécurité et la stack d'observabilité de la plateforme **Homelab Local Kubernetes**.

---

## 🎯 1. Contexte et Objectifs

L'objectif de ce Homelab est de fournir un environnement **Kubernetes autonome, reproductible, hautement disponible
et entièrement automatisé en GitOps** simulant une infrastructure de production complète sur une machine hôte Linux.

### Principes Directeurs

* **Infrastructure as Code (IaC) & Reproductibilité :** Tout l'environnement (outillage CLI, dépendances, manifests)
  est défini de manière déclarative via Nix (Flakes), Makefile et Kustomize/Helm.
* **GitOps à 100% (FluxCD) :** Zéro modification manuelle `kubectl apply` ad-hoc en régime établi ;
  FluxCD est l'unique moteur de réconciliation.
* **Séparation IaaS vs PaaS :** Découplage strict entre la couche d'infrastructure réseau/DNS (`iaas`)
  et la couche applicative/plateforme (`paas`).
* **Sécurité & Zero-Trust :** Gestion centralisée des secrets avec HashiCorp Vault en mode HA Raft
  et injection de secrets à la volée.
* **Observabilité complète à 3 piliers :** Collecte en temps réel des Métriques (Prometheus),
  des Journaux (Loki) et des Traces distribuées (OpenTelemetry / Tempo).

---

## 🏗️ 2. Architecture Globale en Couches (Layered Architecture)

La plateforme est organisée en **5 couches superposées** ayant des dépendances explicites :

```mermaid
flowchart TD
    subgraph L4 ["Couche 4 : Applications & Portails (PaaS)"]
        Gitea["Gitea (Git Forge)<br/>git.homelab.local"]
        Woodpecker["Woodpecker CI (Engine)<br/>woodpecker.homelab.local"]
        Homer["Homer (Dashboard)<br/>homer.homelab.local"]
        Radar["Radar (FluxCD UI)<br/>radar.homelab.local"]
    end

    subgraph L3 ["Couche 3 : Observabilité (PaaS)"]
        Grafana["Grafana (Visualisation)<br/>grafana.homelab.local"]
        Prometheus["Prometheus (Metrics)<br/>prometheus.homelab.local"]
        Alertmanager["Alertmanager<br/>alertmanager.homelab.local"]
        Loki["Loki (Logs)"]
        Tempo["Tempo (Traces OTEL)"]
        Alloy["Grafana Alloy (Agent)"]
        MetricsServer["Metrics-Server"]
    end

    subgraph L2 ["Couche 2 : Services Plateforme & Sécurité (PaaS)"]
        Vault["HashiCorp Vault (HA Raft)<br/>vault.homelab.local"]
        Kyverno["Kyverno (Policy Engine)"]
        CertManager["cert-manager"]
        ExternalDNS["ExternalDNS + CoreDNS + etcd<br/>IP LB: 172.18.100.53"]
    end

    subgraph L1 ["Couche 1 : Réseau & CNI (IaaS)"]
        Cilium["Cilium CNI (Kube-proxy replacement)<br/>IPAM L2 Announcements (172.18.100.0/24)"]
        GatewayAPI["Cilium Envoy Gateway API<br/>IP LB: 172.18.100.1"]
        Reloader["Stakater Reloader<br/>(Auto-Reload ConfigMap/Secrets)"]
    end

    subgraph L0 ["Couche 0 : Socle & Orchestration"]
        Kind["Kubernetes Kind (cluster-home-1)<br/>1 Control-Plane + 2 Workers"]
        Nix["Nix Flake Environment"]
    end

    L4 --> L3
    L3 --> L2
    L2 --> L1
    L1 --> L0
```

---

## 🌐 3. Topologie Réseau & Routage DNS (IaaS)

### 3.1 Allocation Adressage IP & LoadBalancer (Cilium L2 Announcements)

Cilium remplace intégralement `kube-proxy` et fournit une pool d'adresses IP dédiées via le module
**Cilium IPAM L2 Announcements** sur le sous-réseau Docker `172.18.0.0/16` :

| Composant | Type | Adresse IP / Hostname | Port(s) | Description |
| :--- | :--- | :--- | :--- | :--- |
| **Gateway Envoy** | LoadBalancer | `172.18.100.1` | 80, 443 | Point d'entrée unique HTTP/HTTPS pour tous les `HTTPRoute` |
| **CoreDNS** | LoadBalancer | `172.18.100.53` | 53 (UDP/TCP) | Serveur DNS de la plateforme résolvant `*.homelab.local` |
| **etcd DNS** | StatefulSet | `etcd.external-dns.svc` | 2379, 2380 | Backend de stockage des enregistrements `/skydns` |

### 3.2 Séquence de Résolution DNS et Routage Ingress

```mermaid
sequenceDiagram
    autonumber
    participant Host as Machine Hôte (Client)
    participant CoreDNS as CoreDNS (172.18.100.53)
    participant ETCD as etcd (/skydns)
    participant Envoy as Cilium Gateway Envoy (172.18.100.1)
    participant Pod as Pod Applicatif

    Host->>CoreDNS: 1. Requête DNS A "vault.homelab.local"
    CoreDNS->>ETCD: 2. Lecture clé /skydns/local/homelab/vault
    ETCD-->>CoreDNS: 3. Retourne 172.18.100.1
    CoreDNS-->>Host: 4. Réponse A: 172.18.100.1
    Host->>Envoy: 5. GET http://vault.homelab.local/ (Host: vault.homelab.local)
    Envoy->>Envoy: 6. Match HTTPRoute (namespace vault)
    Envoy->>Pod: 7. Forward trafic au Pod (targetPort 8200)
```

---

## 🔒 4. Modèle de Sécurité & Gestion des Secrets (Vault HA)

### 4.1 HashiCorp Vault en Haute Disponibilité (Raft Storage)

Vault est déployé en cluster HA à 3 nœuds (`vault-0`, `vault-1`, `vault-2`) utilisant le moteur de stockage
intégré **Raft** :

* **Auto-Initialization & Auto-Unseal :** Le conteneur sidecar `vault-autounseal`
  ([flux/paas/base/vault/scripts/autounseal.sh](file:///home/qsw/dev/homelab/flux/paas/base/vault/scripts/autounseal.sh))
  s'exécute en arrière-plan :
  * `vault-0` initialise le cluster Raft et enregistre les clés d'unseal dans un Secret Kubernetes `vault-unseal-keys`.
  * `vault-1` et `vault-2` utilisent la directive `retry_join` pour rejoindre `vault-0` et lisent le Secret Kubernetes.
* **Auto-Heal :** Une boucle de surveillance à 15 secondes ré-applique automatiquement les clés d'unseal si un nœud
  repasse en état `Sealed`.

### 4.2 Injection de Secrets aux Pods (Vault Agent Injector)

Les pods applicatifs annotés bénéficient de l'injection automatique de secrets via le webhook de mutation Vault :

* Les secrets sont montés en mémoire vive (`tmpfs`) sous `/vault/secrets/` sans nécessiter de SDK dans les applications.

---

## 📈 5. Stack d'Observabilité & Télémétrie

L'observabilité repose sur le modèle unifié **Grafana Stack + OpenTelemetry** :

```mermaid
flowchart LR
    subgraph Sources ["Sources de données"]
        Kubelet["Kubelet / cAdvisor"]
        NodeExporter["Node Exporter"]
        Containers["Logs Pods (stdout/stderr)"]
        AppsOTEL["Apps OTLP (SDK Traces)"]
    end

    subgraph Collection ["Agent & Pipeline"]
        Alloy["Grafana Alloy (DaemonSet)"]
    end

    subgraph Storage ["Stockage Télémétrique"]
        Prometheus["Prometheus (Metrics)"]
        Loki["Loki (Logs)"]
        Tempo["Tempo (Traces)"]
    end

    subgraph UI ["Visualisation"]
        Grafana["Grafana UI"]
    end

    Kubelet --> Prometheus
    NodeExporter --> Prometheus
    Containers --> Alloy
    AppsOTEL -->|OTLP 4317/4318| Alloy
    Alloy -->|Remote Write| Prometheus
    Alloy -->|Push Logs| Loki
    Alloy -->|Push Traces| Tempo
    Prometheus --> Grafana
    Loki --> Grafana
    Tempo --> Grafana
```

---

## 🔄 6. Arbre de Dépendances et Réconciliation GitOps (FluxCD)

FluxCD gère l'ordre strict de déploiement via le graphe `dependsOn` :

```mermaid
graph TD
    Flux[flux-system] --> GatewayAPI[gateway-api]
    GatewayAPI --> Cilium[cilium]
    Cilium --> Reloader[reloader]
    Cilium --> ExternalDNS[external-dns]
    Cilium --> CertManager[cert-manager]
    Cilium --> Observability[observability]
    Cilium --> Vault[vault]
    Cilium --> Kyverno[kyverno]
    ExternalDNS --> Gitea[gitea]
    ExternalDNS --> Radar[radar]
    ExternalDNS --> Homer[homer]
    Gitea --> Woodpecker[woodpecker]
```

---

## 🌐 7. Annuaire des Services et Interfaces Web

| Service | Domaine HTTP / Endpoint | Namespace | Port Interne | Description |
| :--- | :--- | :--- | :--- | :--- |
| **Homer** | `http://homer.homelab.local` | `homer` | 8080 | **Portail et tableau de bord unifié** |
| **Gitea** | `http://git.homelab.local` | `gitea` | 3000 | Forge Git locale et serveur de dépôts |
| **Woodpecker CI** | `http://woodpecker.homelab.local` | `woodpecker` | 8000 | Moteur d'intégration continue (CI) découplé |
| **Vault** | `http://vault.homelab.local/ui/` | `vault` | 8200 | Interface de gestion des secrets et identités |
| **Grafana** | `http://grafana.homelab.local` | `observability` | 3000 | Visualisation des métriques, logs et traces |
| **Prometheus** | `http://prometheus.homelab.local` | `observability` | 9090 | Console de requête métriques (PromQL) |
| **Alertmanager** | `http://alertmanager.homelab.local` | `observability` | 9093 | Interface de gestion et routage des alertes |
| **Radar UI** | `http://radar.homelab.local` | `radar` | 9000 | Visualiseur d'état et graphe GitOps FluxCD |
| **Hubble UI** | `http://hubble.homelab.local` | `kube-system` | 80 | Observabilité réseau et flux CNI Cilium |
| **Kyverno** | Internal API Server / Webhook | `kyverno` | 9443 | Moteur de politiques de sécurité K8s |
| **Reloader** | Internal Controller | `reloader` | - | Rechargement auto des Pods (ConfigMap/Secrets) |
