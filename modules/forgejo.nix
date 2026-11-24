{
  pkgs,
  config,
  ...
}: let
  dumpDir = config.services.forgejo.dump.backupDir;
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

  services.restic.backups.forgejo-b2 = {
    repository = "b2:forgejo-restic-5e18eb9bd8b2:forgejo";
    environmentFile = config.sops.secrets."restic/b2_env".path;
    passwordFile = config.sops.secrets."restic/password".path;
    initialize = true;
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
}
