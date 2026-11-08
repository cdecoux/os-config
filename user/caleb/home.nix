{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}:
with lib; let
  username = "caleb";
  dotfilesPath = "${config.home.homeDirectory}/os-config/user/${username}/.dotfiles";
  linkedDotfilesPath = "${config.home.homeDirectory}/.dotfiles";
in {
  # The home.packages option allows you to install Nix packages into your
  # environment.
  imports = [
    ./apps/zsh.nix
    ./apps/kitty.nix
    ./apps/solaar.nix
  ];

  config = {
    lib.meta = {
      # Helper function for creating mutable dotfiles that link back to this repo
      mkDotfilesSymLink = path:
        config.lib.file.mkOutOfStoreSymlink
        ("${linkedDotfilesPath}/" + path);
    };

    nixpkgs = {
      config = {
        allowUnfree = true;
      };
    };

    # Let Home Manager install and manage itself.
    programs.home-manager.enable = true;
    programs.firefox.enable = true;
    programs.firefox.configPath = "${config.xdg.configHome}/mozilla/firefox";
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
    # Home Manager needs a bit of information about you and the paths it should
    # manage.
    home = {
      username = "${username}";
      homeDirectory = "/home/${username}";
      # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
      stateVersion = "23.05";
      sessionVariables = {
        EDITOR = "vim";
      };
      packages = with pkgs; [
        gcc
        discord
        pkgs.spotify
        tdrop
        synology-drive-client
        moonlight-qt
        easyeffects
        bitwarden-desktop
        arduino
        libreoffice-still
        vscode
        claude-code
        code-cursor
        obsidian
        (pkgs.dotnetCorePackages.combinePackages [
          pkgs.dotnetCorePackages.sdk_10_0
          pkgs.dotnetCorePackages.sdk_8_0
        ])
        pkgs.godot_4-mono
        pkgs.tenacity
        pkgs.guvcview
        pkgs.jetbrains-toolbox
        pkgs.gnomeExtensions.appindicator
        pkgs.nodejs
      ];

      file = {
        dotfiles = {
          source = config.lib.file.mkOutOfStoreSymlink dotfilesPath;
          target = linkedDotfilesPath;
        };
      };
    };

    i18n.inputMethod = {
      enabled = "fcitx5";
      fcitx5.addons = with pkgs; [
        fcitx5-rime
        rime-data
        rime-emoji
        rime-ice
        pkgs.rime-zhwiki
      ];
    };

    dconf.settings = {
      "org/gnome/shell" = {
        enabled-extensions = ["appindicatorsupport@rgcjonas.gmail.com"];
      };
    };
  };
}
