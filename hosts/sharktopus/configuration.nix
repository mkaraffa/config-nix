{ inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix # generated on the box: nixos-generate-config
    inputs.nixos-hardware.nixosModules.common-cpu-intel
    inputs.nixos-hardware.nixosModules.common-pc-ssd
  ];

  # ---------------------------------------------------------------------------
  # Bootloader — systemd-boot on the SHARED 300 MB ESP (nvme0n1p1). Auto-detects
  # Windows (/EFI/Microsoft/Boot/bootmgfw.efi). Do NOT reformat the ESP.
  # Secure Boot is disabled in BIOS; to keep it on later, adopt lanzaboote the
  # way etherealwake does.
  # ---------------------------------------------------------------------------
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 3; # ESP is small (300 MB)
  boot.loader.timeout = 5; # show menu when a monitor's attached
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "sharktopus";
  networking.networkmanager.enable = true;

  time.hardwareClockInLocalTime = true; # dual-boot clock fix (Windows uses localtime)
  time.timeZone = "America/Los_Angeles";

  local.desktop.enable = true;
  local.gaming.enable = true;

  # Always-on host duties + Home Assistant (see modules/server.nix).
  local.server.enable = true;
  # WoL needs a wired NIC; sharktopus is Wi-Fi-only for now. Set this to
  # "enp87s0" once it is cabled (and confirm ErP/Deep Sleep is off in BIOS).
  local.server.wakeOnLanInterface = null;
  local.homeAssistant.enable = true;

  services.fstrim.enable = true;

  system.stateVersion = "26.05"; # match the release you installed
}
