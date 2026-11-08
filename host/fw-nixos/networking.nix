{...}: {
  networking = {
    hostName = "fw-nixos"; # Define your hostname.
    networkmanager.enable = true;
    firewall.allowedTCPPorts = [5173];
  };
}
