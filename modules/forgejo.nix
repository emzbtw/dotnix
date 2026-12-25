{
  pkgs,
  config,
  ...
}: let
  dumpDir = config.services.forgejo.dump.backupDir;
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
      # default "session" clashes with changedetection-io on localhost
      session.COOKIE_NAME = "forgejo_session";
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

  services.restic.backups.forgejo-drive =
    resticCommon
    // {
      repository = "/mnt/backup/restic/forgejo";
      timerConfig = null;
    };

  # runs when the backup drive is plugged in, see backup-drive.nix
  systemd.services.restic-backups-forgejo-drive = {
    wantedBy = ["backup-drive.target"];
    before = ["backup-drive-unmount.service"];
    unitConfig = {
      RequiresMountsFor = "/mnt/backup";
      OnFailure = ["notify-failure@%n.service"];
      OnSuccess = ["backup-drive-unmount.service"];
    };
  };

  systemd.services.restic-backups-forgejo-b2.unitConfig.OnFailure = ["notify-failure@%n.service"];
}
