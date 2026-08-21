{
  pkgs,
  config,
  ...
}: let
  username = "admin";
in {
  nixpkgs = {
    config = {
      allowUnfree = true;
    };
  };

  imports = [
    ./gitconfig.nix
  ];

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home = {
    username = "${username}";
    homeDirectory = "/home/${username}";
    # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
    stateVersion = "25.05";
    sessionVariables = {
      EDITOR = "vim";
    };
    packages = with pkgs; [
      docker-compose
      docker-buildx
      claude-code
    ];
  };

  sops = {
    age = {
      keyFile = "/vault/homelab/.config/sops/age/keys.txt";
    };

    secrets = {
      "docker.env" = {
        format = "dotenv";
        sopsFile = "${./secrets/docker.env}";
        key = "";
      };
    };
  };
}
