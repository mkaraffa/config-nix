{
  config,
  lib,
  ...
}:
let
  cfg = config.local.server;
in
{
  options.local.server = {
    enable = lib.mkEnableOption "always-on server behaviour (no sleep, wake-on-LAN)";

    wakeOnLanInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "enp87s0";
      description = ''
        Wired interface to arm for Wake-on-LAN, or null to leave it alone.
        WoL does not work over Wi-Fi, so this must name an ethernet device.
        Also requires ErP/Deep Sleep to be DISABLED in the BIOS, otherwise
        the +5V standby rail is cut in S5 and the NIC cannot listen.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # Suspend must be impossible, not merely discouraged. GDM's greeter runs
    # its own gnome-shell as the `gdm` user with separate power settings, so
    # toggling "automatic suspend" in a logged-in GNOME session does NOT
    # cover the logged-out case -- which is this machine's normal state.
    systemd.targets = {
      sleep.enable = false;
      suspend.enable = false;
      hibernate.enable = false;
      hybrid-sleep.enable = false;
    };

    services.logind.settings.Login = {
      HandleLidSwitch = "ignore";
      HandleLidSwitchExternalPower = "ignore";
      IdleAction = "ignore";
    };

    networking.interfaces = lib.mkIf (cfg.wakeOnLanInterface != null) {
      ${cfg.wakeOnLanInterface}.wakeOnLan.enable = true;
    };
  };
}
