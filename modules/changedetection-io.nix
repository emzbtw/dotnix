{
  services.changedetection-io = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 5000;
    # Amazon blocks the plain fetcher
    playwrightSupport = true;
  };

  # Chromium can leak memory
  virtualisation.oci-containers.containers.changedetection-io-playwright.extraOptions = [
    "--memory=1536m"
    "--memory-swap=1536m"
  ];

  systemd.services.changedetection-io.environment.DISABLE_VERSION_CHECK = "true";
}
