{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.server.base;
in
{
  config = lib.mkIf cfg.enable {
    networking = {
      hostName = lib.mkDefault cfg.hostName;
      useDHCP = lib.mkDefault false;
      useNetworkd = lib.mkDefault true;
    };

    systemd.network = {
      enable = lib.mkDefault true;
      networks."10-lan" = {
        matchConfig.Name = cfg.networkInterface;
        address = [ cfg.ipv4Address ];
        gateway = [ cfg.ipv4Gateway ];
        dns = cfg.dnsServers;
        networkConfig = {
          DHCP = "no";
          IPv6AcceptRA = false;
        };
      };
    };

    time.timeZone = lib.mkDefault cfg.timeZone;
    i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";

    boot.loader = {
      systemd-boot.enable = lib.mkDefault true;
      efi.canTouchEfiVariables = lib.mkDefault true;
    };

    hardware = {
      enableRedistributableFirmware = lib.mkDefault true;
      cpu.intel.updateMicrocode = lib.mkIf (cfg.cpuVendor == "intel") (lib.mkDefault true);
      cpu.amd.updateMicrocode = lib.mkIf (cfg.cpuVendor == "amd") (lib.mkDefault true);
    };

    services.fwupd.enable = lib.mkDefault true;

    # Mode serveur sur ancien laptop : capot fermé ignoré, veille/hibernation désactivées, extinction console
    services.logind.settings.Login = lib.mkIf cfg.headlessLaptop {
      HandleLidSwitch = lib.mkDefault "ignore";
      HandleLidSwitchExternalPower = lib.mkDefault "ignore";
      HandleLidSwitchDocked = lib.mkDefault "ignore";
    };

    systemd.targets = lib.mkIf cfg.headlessLaptop {
      sleep.enable = lib.mkDefault false;
      suspend.enable = lib.mkDefault false;
      hibernate.enable = lib.mkDefault false;
      hybrid-sleep.enable = lib.mkDefault false;
    };

    boot.kernelParams = lib.mkIf cfg.headlessLaptop [ "consoleblank=60" ];

    # Compte administrateur déclaratif (accès par clé SSH uniquement)
    users.users.${cfg.adminUser} = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
      openssh.authorizedKeys.keys = cfg.sshAuthorizedKeys;
    };

    security.sudo.wheelNeedsPassword = lib.mkIf cfg.passwordlessSudo (lib.mkDefault false);

    # Durcissement SSH & SOPS via github:q-sw/system-hardening
    hardening = {
      ssh = {
        enable = lib.mkDefault true;
        permitRootLogin = lib.mkDefault "no";
        allowUsers = lib.mkDefault [ cfg.adminUser ];
      };
      sops.enable = lib.mkDefault true;
      pam.immutableUsers = lib.mkDefault true;
    };

    # Gestion Nix et maintenance automatique
    nix = {
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        auto-optimise-store = lib.mkDefault true;
        trusted-users = [
          "root"
          cfg.adminUser
        ];
      };
      gc = {
        automatic = lib.mkDefault true;
        dates = lib.mkDefault "weekly";
        options = lib.mkDefault "--delete-older-than 14d";
      };
    };

    environment.systemPackages = with pkgs; [
      curl
      git
      htop
      jq
      lsof
      tcpdump
      vim
    ];
  };
}
