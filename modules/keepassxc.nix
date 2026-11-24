{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    keepassxc
  ];

  # runs when the backup drive is plugged in, see backup-drive.nix
  systemd.services.keepassxc-drive-copy = {
    description = "Copy the KeePassXC database to the backup drive";
    wantedBy = ["backup-drive.target"];
    before = ["backup-drive-unmount.service"];
    path = [pkgs.coreutils pkgs.findutils];
    unitConfig = {
      RequiresMountsFor = "/mnt/backup";
      OnFailure = ["notify-failure@%n.service"];
    };
    serviceConfig.Type = "oneshot";
    script = ''
      dest=/mnt/backup/keepassxc
      latest="$dest/Passwords-latest.kdbx"
      install -d -m 700 "$dest" "$dest/history"
      # the previous latest moves to history, dated by when it was copied
      if [ -f "$latest" ]; then
        mv "$latest" "$dest/history/Passwords-$(date -r "$latest" +%Y%m%d-%H%M%S).kdbx"
      fi
      install -m 600 /home/emz/Syncthing/keepassxc/Passwords.kdbx "$latest"
      # latest plus the newest 11 in history
      ls -1t "$dest"/history/Passwords-*.kdbx 2>/dev/null | tail -n +12 | xargs -r rm --
    '';
  };
}
