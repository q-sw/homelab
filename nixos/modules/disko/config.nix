{ config, lib, ... }:

let
  cfg = config.homelab.server.disko;
in
{
  config = lib.mkIf cfg.enable {
    disko.devices = {
      disk.main = {
        inherit (cfg) device;
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = cfg.espSize;
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            lvm = {
              size = "100%";
              content = {
                type = "lvm_pv";
                vg = cfg.vgName;
              };
            };
          };
        };
      };

      lvm_vg.${cfg.vgName} = {
        type = "lvm_vg";
        lvs = {
          root = {
            size = cfg.rootSize;
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
              mountOptions = [
                "defaults"
                "noatime"
              ];
            };
          };
          nix = {
            size = cfg.nixSize;
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/nix";
              mountOptions = [
                "defaults"
                "noatime"
                "nodev"
              ];
            };
          };
          var_log = {
            size = cfg.varLogSize;
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/var/log";
              mountOptions = [
                "defaults"
                "nodev"
                "nosuid"
                "noexec"
              ];
            };
          };
          audit = {
            size = cfg.auditSize;
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/var/log/audit";
              mountOptions = [
                "defaults"
                "nodev"
                "nosuid"
                "noexec"
              ];
            };
          };
          rancher = {
            size = "100%FREE";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/var/lib/rancher";
              mountOptions = [
                "defaults"
                "noatime"
                "nodev"
              ];
            };
          };
        };
      };
    };
  };
}
