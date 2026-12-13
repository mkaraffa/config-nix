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
  # Sonoff ZBDongle-P (TI CC2652P). If the dongle is unplugged the container
  # will fail to start until it is reinserted or this is set back to null.
  local.homeAssistant.zigbeeDevice = "/dev/serial/by-id/usb-ITead_Sonoff_Zigbee_3.0_USB_Dongle_Plus_2cae0e9c1122f0118859698fb887153e-if00-port0";

  # Govee LAN API: the scan goes out to multicast 239.255.255.250:4001, but
  # devices reply unicast to port 4002. That is a different tuple, so conntrack
  # does not treat it as related and the default-deny input policy drops it.
  networking.firewall.allowedUDPPorts = [
    4001
    4002
  ];

  # Home Assistant's HomeKit Bridge is discovered over mDNS but pairs over a
  # TCP port chosen at setup time -- 21064 here, not the documented 21063.
  # Without this an iPhone finds the bridge and then times out pairing.
  # If the bridge is removed and re-added, re-check with: ss -tln
  networking.firewall.allowedTCPPorts = [ 21064 ];

  services.fstrim.enable = true;

  system.stateVersion = "26.05"; # match the release you installed
}
