{ lib, ... }:

{
  options.homelab.server.k3s = {
    enable = lib.mkEnableOption "Cluster Kubernetes k3s bare-metal préparé pour Cilium (sans Flannel, kube-proxy, Traefik ni ServiceLB)";

    role = lib.mkOption {
      type = lib.types.enum [
        "server"
        "agent"
      ];
      default = "server";
      description = "Rôle du nœud k3s (server = control-plane + workloads, agent = worker).";
    };

    clusterInit = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Initialise un cluster etcd embarqué (permet d'ajouter d'autres serveurs HA ultérieurement).";
    };

    nodeIP = lib.mkOption {
      type = lib.types.str;
      default = "192.168.1.50";
      description = "Adresse IPv4 LAN du nœud annoncée à l'API Kubernetes et ajoutée au certificat TLS SAN.";
    };

    clusterCidr = lib.mkOption {
      type = lib.types.str;
      default = "10.10.0.0/16";
      description = "CIDR IPv4 attribué aux Pods (doit correspondre à l'overlay Cilium baremetal).";
    };

    serviceCidr = lib.mkOption {
      type = lib.types.str;
      default = "10.11.0.0/16";
      description = "CIDR IPv4 attribué aux Services Kubernetes.";
    };

    extraTlsSans = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Noms DNS ou IPs supplémentaires ajoutés au certificat de l'API Kubernetes.";
    };

    insecureRegistries = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        "git.homelab.local" = "192.168.1.200";
      };
      description = "Registres OCI HTTP internes (hôte -> IP LAN) ajoutés à /etc/hosts et /etc/rancher/k3s/registries.yaml.";
    };
  };

  imports = [ ./config.nix ];
}
