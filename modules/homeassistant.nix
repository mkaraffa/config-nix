{
  config,
  lib,
  ...
}:
let
  cfg = config.local.homeAssistant;
in
{
  options.local.homeAssistant = {
    enable = lib.mkEnableOption "Home Assistant, running as a rootful podman container";

    stateDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/hass";
      description = ''
        Host directory bind-mounted as Home Assistant's /config. Kept as a
        plain bind mount rather than a named volume so it is trivial to back
        up (restic is already in systemPackages) and to migrate to other
        hardware later.
      '';
    };

    zigbeeDevice = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/dev/serial/by-id/usb-ITead_Sonoff_Zigbee_3.0_USB_Dongle_Plus_xxxx-if00-port0";
      description = ''
        Host path of a Zigbee coordinator to pass into the container. Use the
        /dev/serial/by-id symlink, not /dev/ttyUSB0 — USB enumeration order is
        not stable across reboots. Mapped to /dev/ttyUSB0 inside the container,
        which is the path ZHA should be pointed at.
      '';
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Open TCP 8123 on the LAN for the Home Assistant web UI.";
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.podman = {
      enable = true;
      autoPrune.enable = true;
    };

    virtualisation.oci-containers = {
      backend = "podman";
      containers.homeassistant = {
        image = "ghcr.io/home-assistant/home-assistant:stable";
        autoStart = true;
        volumes = [ "${cfg.stateDir}:/config" ];
        environment.TZ = config.time.timeZone;
        extraOptions = [
          # Host networking is required for mDNS/SSDP device discovery, and
          # for any topology scanner to see the LAN as a peer rather than
          # from behind a NAT bridge.
          "--network=host"
          # Raw sockets: real ICMP ping and MAC addresses in scan results.
          # Without this you silently fall back to slower TCP connect scans.
          "--cap-add=NET_RAW"
        ]
        ++ lib.optionals (cfg.zigbeeDevice != null) [
          "--device=${cfg.zigbeeDevice}:/dev/ttyUSB0"
        ];
      };
    };

    systemd.tmpfiles.rules = [ "d ${cfg.stateDir} 0750 root root -" ];

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ 8123 ];
  };
}
