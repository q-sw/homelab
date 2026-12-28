{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.server.k3s;
  tlsSans = [
    cfg.nodeIP
    config.networking.hostName
    "${config.networking.hostName}.homelab.local"
  ]
  ++ cfg.extraTlsSans;
  yamlFormat = pkgs.formats.yaml { };
  registriesYaml = yamlFormat.generate "k3s-registries.yaml" {
    mirrors = lib.mapAttrs (host: _ip: {
      endpoint = [ "http://${host}" ];
    }) cfg.insecureRegistries;
  };
  registryHosts = lib.foldlAttrs (
    acc: host: ip:
    acc // { ${ip} = (acc.${ip} or [ ]) ++ [ host ]; }
  ) { } cfg.insecureRegistries;
in
{
  config = lib.mkIf cfg.enable {
    # Modules noyau requis par containerd et Cilium eBPF
    boot.kernelModules = [
      "br_netfilter"
      "overlay"
    ];

    # Règles d'audit allégées sur un nœud K8s pour préserver les IOPS /var/log/audit
    hardening.auditd.profile = lib.mkDefault "minimal";

    # k3s nu : Cilium gère le CNI, kube-proxy, L2 Announcements et Gateway API
    services.k3s = {
      enable = lib.mkDefault true;
      inherit (cfg) role clusterInit;
      extraFlags = lib.concatStringsSep " " (
        [
          "--node-ip=${cfg.nodeIP}"
          "--flannel-backend=none"
          "--disable-network-policy"
          "--disable-kube-proxy"
          "--disable=traefik"
          "--disable=servicelb"
          "--cluster-cidr=${cfg.clusterCidr}"
          "--service-cidr=${cfg.serviceCidr}"
          "--write-kubeconfig-mode=0640"
          "--write-kubeconfig-group=wheel"
        ]
        ++ map (san: "--tls-san=${san}") tlsSans
      );
    };

    # Pare-feu hôte : ports K8s API, Kubelet, Cilium/Hubble, Gateway HTTP/HTTPS et CoreDNS
    networking.firewall = {
      # Obligatoire avec Cilium eBPF : le rpfilter strict NixOS (table mangle) droppe
      # les paquets retour arrivant sur les interfaces veth lxc* (routés via cilium_host).
      checkReversePath = lib.mkDefault false;
      allowedTCPPorts = [
        53 # CoreDNS LoadBalancer
        80 # Cilium Gateway HTTP
        443 # Cilium Gateway HTTPS
        2379 # etcd client (extensible HA)
        2380 # etcd peer (extensible HA)
        4240 # Cilium health checks
        4244 # Hubble server
        4245 # Hubble relay
        6443 # Kubernetes API server
        10250 # Kubelet metrics/exec
      ];
      allowedUDPPorts = [
        53 # CoreDNS LoadBalancer
        8472 # Cilium VXLAN overlay
        51820 # Cilium WireGuard encryption
      ];
      # Interfaces virtuelles Cilium autorisées localement
      trustedInterfaces = [
        "cilium_host"
        "cilium_net"
        "cilium_vxlan"
        "lxc+"
      ];
    };

    # Registres OCI HTTP internes (ex: Gitea local via Cilium Gateway)
    networking.hosts = lib.mkIf (cfg.insecureRegistries != { }) registryHosts;

    environment.etc."rancher/k3s/registries.yaml" = lib.mkIf (cfg.insecureRegistries != { }) {
      source = registriesYaml;
    };

    systemd.services.k3s.restartTriggers = lib.optionals (cfg.insecureRegistries != { }) [
      registriesYaml
    ];

    # Outils K8s utiles en diagnostic local sur le serveur
    environment.systemPackages = with pkgs; [
      kubectl
      kubernetes-helm
      cilium-cli
    ];
  };
}
