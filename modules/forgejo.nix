{
  pkgs,
  config,
  utils,
  ...
}: let
  dumpDir = config.services.forgejo.dump.backupDir;
  driveDevice = "/dev/disk/by-uuid/8c2f751c-d436-4411-92d2-a02709cb7cb9";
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
    };
  };

  systemd.services.restic-backups-forgejo-b2.unitConfig.OnFailure = ["notify-failure@%n.service"];

  # system units have no session bus, so send through emz's
  systemd.services."notify-failure@" = {
    description = "Desktop notification for failed %i";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.util-linux}/bin/runuser -u emz -- ${pkgs.coreutils}/bin/env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus ${pkgs.libnotify}/bin/notify-send -u critical \"Backup failed\" \"%i, see journalctl -u %i\"";
    };
  };
}
