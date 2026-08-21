{pkgs, ...}: {
  nix.settings.experimental-features = ["nix-command" "flakes"];

  environment.systemPackages = with pkgs; [
    git
    lshw
    toybox
    vim
    wget
    gnumake
    home-manager
    htop
    curl
    usbutils
    bind
    fastfetch
    go-task
    sops
  ];

  virtualisation.docker = {
    enable = true;
    daemon.settings = {
      features.containerd-snapshotter = true;
      insecure-registries = ["homelab-nix:5000"];
    };
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    liberation_ttf
    fira-code
    fira-code-symbols
    mplus-outline-fonts.githubRelease
    dina-font
    proggyfonts
  ];
}
