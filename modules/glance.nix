{
  config,
  pkgs,
  ...
}: {
  environment.systemPackages = with pkgs; [
    glance
  ];

  # API keys for the Homelab page widgets, read as ${VAR} in the Glance YAML
  sops.templates."glance.env" = {
    owner = "emz";
    mode = "0400";
    restartUnits = ["glance.service"];
    content = ''
      SONARR_API_KEY=${config.sops.placeholder."sonarr/api_key"}
      SONARR_ANIME_API_KEY=${config.sops.placeholder."sonarr-anime/api_key"}
      RADARR_API_KEY=${config.sops.placeholder."radarr/api_key"}
      SABNZBD_API_KEY=${config.sops.placeholder."sabnzbd/api_key"}
      JELLYFIN_API_KEY=${config.sops.placeholder."jellyfin/api_key"}
      SEERR_API_KEY=${config.sops.placeholder."seerr/api_key"}
    '';
  };

  # Glance self-hosted dashboard
  systemd.services.glance = {
    description = "Glance dashboard";
    after = ["network-online.target"];
    wants = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      ExecStart = "${pkgs.glance}/bin/glance -config /home/emz/glance/config/glance.yml";
      EnvironmentFile = config.sops.templates."glance.env".path;
      User = "emz";
      Group = "users";
      Restart = "on-failure";
    };
  };
}
