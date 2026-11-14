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
  systemd.services.flick = {
    after = ["ivpn-service.service"];
    wants = ["ivpn-service.service"];
    serviceConfig.ExecStartPost = "-+${pkgs.bash}/bin/sh -c 'echo $MAINPID > /sys/fs/cgroup/net_cls/ivpn-exclude/cgroup.procs'";
  };
}
