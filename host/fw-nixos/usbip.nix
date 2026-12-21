# USB/IP: export the Steam Controller to the Windows gaming PC so it shows up
# there as a native USB device, bypassing Moonlight's gamepad emulation.
#
# Status: parked. The wired controller (28de:1302) attaches on Windows and Steam
# claims it (lizard mode turns off), but inputs never register -- Steam's
# outbound control transfers land while the interrupt IN reports carrying
# button/stick data do not come back. Untested: the wireless puck (28de:1304),
# which should avoid the problem by handling the radio link on the dongle rather
# than round-tripping every input report over the network.
#
# Usage once imported and rebuilt:
#   usbip list -l                       # find the busid; auto-bind should
#                                       # already show driver = usbip-host
#   sudo usbip unbind -b <busid>        # hand the controller back to local Linux
# On Windows: usbip.exe attach -r <this-host-ip> -b <busid>
{
  config,
  pkgs,
  ...
}: {
  environment.systemPackages = [
    config.boot.kernelPackages.usbip # provides usbip and usbipd
  ];

  boot.kernelModules = [
    "usbip-core"
    "usbip-host" # export local USB devices (this machine is the server)
  ];

  # NOTE: usbipd has no authentication whatsoever -- anything that can reach
  # this port can enumerate and attach any bound device. Scope this to the
  # gaming PC rather than the whole LAN before leaving it enabled.
  networking.firewall.allowedTCPPorts = [3240];

  systemd.services.usbipd = {
    description = "USB/IP host daemon";
    after = ["network.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      ExecStart = "${config.boot.kernelPackages.usbip}/bin/usbipd";
      Restart = "on-failure";
    };
  };

  # Auto-export the Steam Controller (1302) and its wireless puck (1304) to
  # usbip-host whenever either is plugged in. %k on a usb_device is the busid
  # (e.g. 5-1.1.2), so this follows the device across physical ports instead of
  # pinning one busid.
  #
  # Caveat: while a device is bound to usbip-host it does not work locally on
  # Linux -- Steam's own 60-steam-input.rules still fires, but the driver is
  # gone. Run `usbip unbind` to use the controller on this machine.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="28de", ATTR{idProduct}=="1302", TAG+="systemd", ENV{SYSTEMD_WANTS}+="usbip-bind@%k.service"
    ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="28de", ATTR{idProduct}=="1304", TAG+="systemd", ENV{SYSTEMD_WANTS}+="usbip-bind@%k.service"
  '';

  systemd.services."usbip-bind@" = {
    description = "Bind USB device %i to usbip-host";
    wants = ["usbipd.service"];
    after = ["usbipd.service"];
    serviceConfig = {
      # Deliberately not RemainAfterExit: the unit must fall back to inactive so
      # replugging into the same port re-triggers the bind.
      Type = "oneshot";
      ExecStart = "${config.boot.kernelPackages.usbip}/bin/usbip bind -b %i";
    };
  };
}
