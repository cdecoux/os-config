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
    ./apps/mic-stream.nix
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
        GSETTINGS_SCHEMA_DIR = "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.pname}-${pkgs.gtk3.version}/glib-2.0/schemas";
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
        libreoffice-fresh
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
        pkgs.losslesscut-bin
        pkgs.obs-cmd
        pkgs.kdePackages.kdenlive
        pkgs.gtk3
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
      ];
    };

    dconf.settings = {
      "org/gnome/shell" = {
        enabled-extensions = ["appindicatorsupport@rgcjonas.gmail.com"];
      };

      "org/gnome/settings-daemon/plugins/media-keys" = {
        custom-keybindings = [
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1/"
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom2/"
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom3/"
        ];
      };

      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
        name = "OBS Save Replay Buffer";
        command = "${pkgs.obs-cmd}/bin/obs-cmd --websocket obsws://127.0.0.1:4455 replay save";
        binding = "<Alt>F1";
      };

      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1" = {
        name = "Kitty Dropdown Terminal";
        command = "tdrop -mta kitty --listen-on unix:/tmp/kitty.sock";
        binding = "<Alt>grave";
      };

      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom2" = {
        name = "OBS Start Replay Buffer";
        command = "${pkgs.obs-cmd}/bin/obs-cmd --websocket obsws://127.0.0.1:4455 replay start";
        binding = "<Alt>F9";
      };

      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom3" = {
        name = "OBS Stop Replay Buffer";
        command = "${pkgs.obs-cmd}/bin/obs-cmd --websocket obsws://127.0.0.1:4455 replay stop";
        binding = "<Alt>F11";
      };
    };
  };
}
