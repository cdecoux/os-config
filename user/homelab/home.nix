{
  pkgs,
  config,
  ...
}: let
  username = "admin";
  containersPath = "${config.home.homeDirectory}/containers";
in {
  nixpkgs = {
    config = {
      allowUnfree = true;
    };
  };

  imports = [
    ./gitconfig.nix
    ./homelab-services.nix
    ./minecraft-backup.nix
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
    ];

    file = {
      containers = {
        source = "${./containers}";
        target = containersPath;
      };
    };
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

  systemd.user.services.homelab-docker = {
    Install.WantedBy = ["default.target"];
    Unit = {
      Description = "Homelab docker containers via docker-compose";
      Wants = "sops-nix.service";
      After = ["vault-homelab.mount" "vault-media.mount"];
      RequiresMountsFor = ["/vault/homelab" "/vault/media"];
    };
    Service = {
      User = "admin";
      Group = "admin";
      Type = "simple";
      Restart = "on-failure";
      RestartSec = "30";
      WorkingDirectory = containersPath;
      EnvironmentFile = "${config.xdg.configHome}/sops-nix/secrets/docker.env";
      Environment = "COMPOSE_PROJECT_NAME=homelab";
      ExecStart = "/run/current-system/sw/bin/docker compose up --build --remove-orphans";
      ExecStop = "/run/current-system/sw/bin/docker compose stop";
      ExecReload = "/run/current-system/sw/bin/docker compose up --build --remove-orphans";
    };
  };

  # systemd.user.paths.homelab-docker = {
  #   Unit.Description = "Watch docker-compose.yaml for changes";
  #   Install.WantedBy = ["default.target"];
  #   Path = {
  #     # Watch the symlink itself for changes (when home-manager updates it)
  #     PathChanged = containersPath;
  #     Unit = "homelab-docker.service";
  #   };
  # };
}
