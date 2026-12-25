{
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

  systemd.services.changedetection-io.environment.DISABLE_VERSION_CHECK = "true";
}
