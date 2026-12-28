{ lib, ... }:

{
  options.homelab.server.disko = {
    enable = lib.mkEnableOption "Partitionnement déclaratif Disko GPT + LVM persistant (headless, sans LUKS) avec partitions durcies";

    device = lib.mkOption {
      type = lib.types.str;
      default = "/dev/nvme0n1";
      description = "Disque physique cible pour l'installation (ex: /dev/nvme0n1 ou /dev/sda).";
    };

    espSize = lib.mkOption {
      type = lib.types.str;
      default = "1G";
      description = "Taille de la partition EFI System Partition (/boot).";
    };

    rootSize = lib.mkOption {
      type = lib.types.str;
      default = "40G";
      description = "Taille du volume logique racine (/).";
    };

    nixSize = lib.mkOption {
      type = lib.types.str;
      default = "60G";
      description = "Taille du volume logique dédié au Nix store (/nix).";
    };

    varLogSize = lib.mkOption {
      type = lib.types.str;
      default = "10G";
      description = "Taille du volume logique pour les journaux (/var/log).";
    };

    auditSize = lib.mkOption {
      type = lib.types.str;
      default = "5G";
      description = "Taille du volume logique dédié à auditd (/var/log/audit).";
    };

    vgName = lib.mkOption {
      type = lib.types.str;
      default = "vg_homelab";
      description = "Nom du Volume Group LVM.";
    };
  };

  imports = [ ./config.nix ];
}
