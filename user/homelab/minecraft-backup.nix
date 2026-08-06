{pkgs, ...}: let
  dataDir = "/home/admin/minecraft-data";
  backupDir = "/vault/homelab/volumes/minecraft/backup";
in {
  systemd.user.tmpfiles.rules = [
    "d ${dataDir} 0755 - - -"
  ];

  systemd.user.services.minecraft-backup = {
    Unit.Description = "Minecraft world backup to NAS";
    Service = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "minecraft-backup" ''
        set -euo pipefail
        DOCKER="/run/current-system/sw/bin/docker"

        # Skip if container isn't running
        if ! $DOCKER inspect -f '{{.State.Running}}' minecraft 2>/dev/null | grep -q true; then
          echo "minecraft container not running, skipping backup"
          exit 0
        fi

        $DOCKER exec minecraft rcon-cli save-off
        $DOCKER exec minecraft rcon-cli save-all
        sleep 5

        mkdir -p ${backupDir}
        ${pkgs.rsync}/bin/rsync -a --delete ${dataDir}/ ${backupDir}/

        $DOCKER exec minecraft rcon-cli save-on
      '';
    };
  };

  systemd.user.timers.minecraft-backup = {
    Unit.Description = "Minecraft world backup every 6 hours";
    Install.WantedBy = ["timers.target"];
    Timer = {
      OnCalendar = "0/6:00:00";
      Persistent = true;
    };
  };
}

