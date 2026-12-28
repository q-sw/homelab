{
  imports = [
    ./hardware.nix
  ];

  # ============================================================================
  # Configuration du serveur physique homelab-node-01
  # Ajuster ces paramètres selon votre matériel et votre LAN avant `make server-install`.
  # ============================================================================
  homelab.server = {
    base = {
      enable = true;
      hostName = "homelab-node-01";
      adminUser = "qsw";
      # TODO: remplacer par votre clé SSH publique réelle (`cat ~/.ssh/id_ed25519.pub`)
      sshAuthorizedKeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPlaceholderReplaceWithYourRealSSHPublicKey qsw@thinkpad"
      ];
      networkInterface = "en*";
      ipv4Address = "192.168.1.50/24";
      ipv4Gateway = "192.168.1.1";
      dnsServers = [
        "1.1.1.1"
        "9.9.9.9"
      ];
      cpuVendor = "intel"; # "intel" | "amd" | "none"
    };

    disko = {
      enable = true;
      device = "/dev/nvme0n1"; # ou /dev/sda selon votre disque physique
      espSize = "1G";
      rootSize = "40G";
      nixSize = "60G";
      varLogSize = "10G";
      auditSize = "5G";
    };

    k3s = {
      enable = true;
      role = "server";
      clusterInit = true;
      nodeIP = "192.168.1.50";
      clusterCidr = "10.10.0.0/16";
      serviceCidr = "10.11.0.0/16";
    };
  };

  system.stateVersion = "25.11";
}
