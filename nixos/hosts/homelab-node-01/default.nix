{
  imports = [
    ./hardware.nix
  ];

  # ============================================================================
  # Configuration du serveur physique homelab-node-01
  # Matériel relevé : Dell (Intel Core i7-7700HQ 8c, 15 GiB RAM, UEFI,
  # SATA 465.8 GiB ST500LM021-1KJ152, Ethernet Intel I219-LM enp0s31f6).
  # ============================================================================
  homelab.server = {
    base = {
      enable = true;
      hostName = "homelab-node-01";
      adminUser = "qsw";
      sshAuthorizedKeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFpInWJdjCBBvPe9YFmbui/x7Xmuiu1yNOgSg5p8yume"
      ];
      networkInterface = "enp0s31f6";
      ipv4Address = "192.168.1.50/24";
      ipv4Gateway = "192.168.1.1";
      dnsServers = [
        "1.1.1.1"
        "9.9.9.9"
      ];
      cpuVendor = "intel";
      headlessLaptop = true;
    };

    disko = {
      enable = true;
      # Identifiant persistant by-id pour /dev/sda (465.8 GiB) — évite toute confusion avec /dev/sdb (clé USB)
      device = "/dev/disk/by-id/ata-ST500LM021-1KJ152_W62KJQRW";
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
      insecureRegistries = {
        "git.homelab.local" = "192.168.1.200";
      };
    };
  };

  system.stateVersion = "25.11";
}
