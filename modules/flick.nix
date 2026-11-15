{
  config,
  pkgs,
  ...
}: {
  services.flick = {
    enable = true;
    environmentFile = config.sops.secrets."flick-football-data-api-key".path;
  };

  # Sky's EPG blocks IVPN exit IPs, so run Flick outside the tunnel
  # (same as `ivpn exclude`). "-": Flick still starts if this fails.
  # At boot IVPN can create the cgroup after Flick starts, so wait for it
  # (60s limit).
  systemd.services.flick = {
    after = ["ivpn-service.service"];
    wants = ["ivpn-service.service"];
    serviceConfig.ExecStartPost = "-+${pkgs.writeShellScript "flick-ivpn-exclude" ''
      cg=/sys/fs/cgroup/net_cls/ivpn-exclude/cgroup.procs
      for _ in {1..60}; do
        [ -e "$cg" ] && echo "$MAINPID" > "$cg" && exit 0
        sleep 1
      done
      echo "ivpn-exclude cgroup missing after 60s" >&2
      exit 1
    ''}";
  };
}
