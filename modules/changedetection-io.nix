{pkgs, ...}: let
  # -t 0 keeps it up until dismissed, noctalia expires critical ones too
  # noctalia has no clickable links, so a button opens the one shown
  # only for these shops, so a spoofed alert can't open anything else
  showAlert = pkgs.writeShellScript "changedetection-alert" ''
    url=$(grep -oE 'https://(www\.amazon\.co\.uk)/[^[:space:]<>"]+' <<< "$message" | tail -1)
    clicked=$(notify-send -u critical -t 0 ''${url:+-A "open=Open page"} -- "$title" "$message")
    # systemd-run so the browser outlives this service
    [ "$clicked" = open ] && systemd-run --user --collect ${pkgs.xdg-utils}/bin/xdg-open "$url"
  '';
in {
  services.changedetection-io = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 5000;
    # Amazon blocks the plain fetcher
    playwrightSupport = true;
  };

  virtualisation.oci-containers.containers.changedetection-io-playwright = {
    # update the image on start
    pull = "newer";
    # Chromium can leak memory
    extraOptions = [
      "--memory=1536m"
      "--memory-swap=1536m"
    ];
  };
  # removes the old images
  virtualisation.podman.autoPrune.enable = true;

  systemd.services.changedetection-io = {
    environment.DISABLE_VERSION_CHECK = "true";
    # wait for the Chromium container, checks fail without it
    after = ["podman-changedetection-io-playwright.service"];
  };

  services.ntfy-sh = {
    enable = true;
    settings = {
      base-url = "http://127.0.0.1:2586";
      listen-http = "127.0.0.1:2586";
    };
  };

  # shows ntfy alerts on the desktop, resuming from the last one shown
  systemd.user.services.changedetection-notify = {
    after = ["graphical-session.target" "noctalia.service"];
    partOf = ["graphical-session.target"];
    wantedBy = ["graphical-session.target"];
    path = [pkgs.bash pkgs.libnotify pkgs.ntfy-sh];
    serviceConfig = {
      StateDirectory = "changedetection-notify";
      Restart = "always";
      RestartSec = 5;
    };
    script = ''
      cd "$STATE_DIRECTORY"
      exec ntfy subscribe --since "$(cat last-id || echo all)" \
        http://127.0.0.1:2586/changedetection \
        '${showAlert} & echo "$id" > last-id'
    '';
  };
}
