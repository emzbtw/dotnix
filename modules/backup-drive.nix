{
  pkgs,
  utils,
  ...
}: let
  driveDevice = "/dev/disk/by-uuid/8c2f751c-d436-4411-92d2-a02709cb7cb9";
  # system units have no session bus, so send through emz's
  notifySend = "${pkgs.util-linux}/bin/runuser -u emz -- ${pkgs.coreutils}/bin/env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus ${pkgs.libnotify}/bin/notify-send";
in {
  # noauto: mounted by the drive jobs, so boot and switch never wait for an absent drive
  fileSystems."/mnt/backup" = {
    device = driveDevice;
    fsType = "ext4";
    options = ["noauto" "nofail" "noatime" "x-gvfs-show"];
  };

  # drive jobs are wantedBy this and ordered before backup-drive-unmount, which the
  # forgejo restic job starts on success; BindsTo stops it on unplug so the next plug-in starts it again
  systemd.targets.backup-drive = {
    description = "Backup drive plugged in";
    wantedBy = ["${utils.escapeSystemdPath driveDevice}.device"];
    bindsTo = ["${utils.escapeSystemdPath driveDevice}.device"];
    after = ["${utils.escapeSystemdPath driveDevice}.device"];
  };

  # separate unit: the restic job's PrivateTmp namespace can't unmount for the host
  systemd.services.backup-drive-unmount = {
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
    serviceConfig = {
      Type = "oneshot";
      # notify-send fails until noctalia is up
      Restart = "on-failure";
      RestartSec = "1min";
    };
    script = ''
      if [ -z "$(${pkgs.findutils}/bin/find /var/lib/backup-drive/last-success -mtime -30 2>/dev/null)" ]; then
        # -t 0 keeps it up until dismissed
        ${pkgs.libnotify}/bin/notify-send -u critical -t 0 "Backup drive" "No drive backup in 30 days, plug it in."
      fi
    '';
  };

  systemd.user.timers.backup-drive-reminder = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };

  systemd.services."notify-failure@" = {
    description = "Desktop notification for failed %i";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${notifySend} -u critical \"Backup failed\" \"%i, see journalctl -u %i\"";
    };
  };
}
