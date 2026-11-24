{
  pkgs,
  config,
  utils,
  ...
}: let
  dumpDir = config.services.forgejo.dump.backupDir;
  driveDevice = "/dev/disk/by-uuid/8c2f751c-d436-4411-92d2-a02709cb7cb9";
  # system units have no session bus, so send through emz's
  notifySend = "${pkgs.util-linux}/bin/runuser -u emz -- ${pkgs.coreutils}/bin/env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus ${pkgs.libnotify}/bin/notify-send";
  resticCommon = {
    passwordFile = config.sops.secrets."restic/password".path;
    initialize = true;
    runCheck = true;
    paths = [dumpDir];
    backupPrepareCommand = ''
      ${pkgs.coreutils}/bin/rm -f ${dumpDir}/*
      ${pkgs.systemd}/bin/systemctl start forgejo-dump.service
    '';
    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
  };
in {
  services.forgejo = {
    enable = true;
    settings = {
      server = {
        HTTP_ADDR = "127.0.0.1";
        START_SSH_SERVER = true;
        SSH_LISTEN_HOST = "127.0.0.1";
        SSH_PORT = 2222;
      };
      service.DISABLE_REGISTRATION = true;
    };
    dump = {
      enable = true;
      # uncompressed so restic can dedupe unchanged data across dumps
      type = "tar";
    };
  };

  # restic triggers the dump, the module's timer is not Persistent
  systemd.timers.forgejo-dump.enable = false;

  services.restic.backups.forgejo-b2 =
    resticCommon
    // {
      repository = "b2:forgejo-restic-5e18eb9bd8b2:forgejo";
      environmentFile = config.sops.secrets."restic/b2_env".path;
    };

  # noauto: mounted by the drive job, so boot and switch never wait for an absent drive
  fileSystems."/mnt/backup" = {
    device = driveDevice;
    fsType = "ext4";
    options = ["noauto" "nofail" "noatime" "x-gvfs-show"];
  };

  services.restic.backups.forgejo-drive =
    resticCommon
    // {
      repository = "/mnt/backup/restic/forgejo";
      timerConfig = null;
    };

  # run on plug-in instead of on a timer
  systemd.services.restic-backups-forgejo-drive = {
    wantedBy = ["${utils.escapeSystemdPath driveDevice}.device"];
    unitConfig = {
      RequiresMountsFor = "/mnt/backup";
      OnFailure = ["notify-failure@%n.service"];
      OnSuccess = ["forgejo-drive-unmount.service"];
    };
  };

  # separate unit: the restic job's PrivateTmp namespace can't unmount for the host
  systemd.services.forgejo-drive-unmount = {
    description = "Unmount the backup drive after a successful backup";
    path = [pkgs.systemd pkgs.util-linux];
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "backup-drive";
    };
    script = ''
      touch /var/lib/backup-drive/last-success
      if systemctl stop mnt-backup.mount && ! mountpoint -q /mnt/backup; then
        ${notifySend} "Drive backup done" "Safe to unplug."
      else
        ${notifySend} -u critical "Drive backup done" "/mnt/backup is still in use, unmount it before unplugging."
      fi
    '';
  };

  # user unit so it runs inside the session and the notification is seen
  systemd.user.services.backup-drive-reminder = {
    description = "Remind to plug in the backup drive";
    serviceConfig.Type = "oneshot";
    script = ''
      if [ -z "$(${pkgs.findutils}/bin/find /var/lib/backup-drive/last-success -mtime -30 2>/dev/null)" ]; then
        ${pkgs.libnotify}/bin/notify-send "Backup drive" "No drive backup in 30 days, plug it in."
      fi
    '';
  };

  systemd.user.timers.backup-drive-reminder = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "monthly";
      Persistent = true;
    };
  };

  systemd.services.restic-backups-forgejo-b2.unitConfig.OnFailure = ["notify-failure@%n.service"];

  systemd.services."notify-failure@" = {
    description = "Desktop notification for failed %i";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${notifySend} -u critical \"Backup failed\" \"%i, see journalctl -u %i\"";
    };
  };
}
