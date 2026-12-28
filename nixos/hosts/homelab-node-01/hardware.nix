{ modulesPath, ... }:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  # Pilotes initrd génériques couvrant NVMe, SATA/AHCI, USB et tests VM VirtIO/QEMU
  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usbhid"
    "sd_mod"
    "virtio_pci"
    "virtio_scsi"
    "virtio_blk"
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
}
