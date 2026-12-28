{ lib, ... }:

{
  options.homelab.server.base = {
    enable = lib.mkEnableOption "Socle système du serveur physique homelab (réseau statique, admin, SSH, SOPS, GC)";

    hostName = lib.mkOption {
      type = lib.types.str;
      default = "homelab-node-01";
      description = "Nom d'hôte du serveur physique.";
    };

    adminUser = lib.mkOption {
      type = lib.types.str;
      default = "qsw";
      description = "Compte administrateur principal autorisé en SSH et sudo (wheel).";
    };

    sshAuthorizedKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Clés publiques SSH autorisées pour le compte administrateur.";
    };

    networkInterface = lib.mkOption {
      type = lib.types.str;
      default = "en*";
      description = "Nom ou motif systemd-networkd de l'interface Ethernet LAN (ex: enp2s0 ou en*).";
    };

    ipv4Address = lib.mkOption {
      type = lib.types.str;
      default = "192.168.1.50/24";
      description = "Adresse IPv4 statique avec masque CIDR sur le LAN.";
    };

    ipv4Gateway = lib.mkOption {
      type = lib.types.str;
      default = "192.168.1.1";
      description = "Passerelle IPv4 par défaut sur le LAN.";
    };

    dnsServers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "1.1.1.1"
        "9.9.9.9"
      ];
      description = "Serveurs DNS amont utilisés par le serveur physique.";
    };

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = "Europe/Paris";
      description = "Fuseau horaire du serveur.";
    };

    cpuVendor = lib.mkOption {
      type = lib.types.enum [
        "intel"
        "amd"
        "none"
      ];
      default = "intel";
      description = "Fournisseur CPU pour les mises à jour de microcode matériel.";
    };

    headlessLaptop = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Empêche la mise en veille à la fermeture du capot et désactive suspend/hibernate (pour un ancien laptop utilisé en serveur).";
    };

    passwordlessSudo = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Autorise sudo sans mot de passe pour le groupe wheel (requis par Colmena en mode clé SSH uniquement sans mot de passe local).";
    };
  };

  imports = [ ./config.nix ];
}
