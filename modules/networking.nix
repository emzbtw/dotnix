{...}: {
  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking = {
    networkmanager.enable = true;
    networkmanager.dns = "systemd-resolved";

    # ControlD free ads & tracking profile over DoT, Quad9 after it. All free
    # profiles share 76.76.2.11; the TLS hostname picks the profile. resolved
    # ignores FallbackDNS once DNS= is set, so Quad9 is repeated here.
    nameservers = [
      "76.76.2.11#p2.freedns.controld.com"
      "2606:1a40::11#p2.freedns.controld.com"
      "9.9.9.9#dns.quad9.net"
      "2620:fe::fe#dns.quad9.net"
    ];
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSSEC = "false";
      Domains = ["~."];
      DNSOverTLS = "true";
      FallbackDNS = [
        "9.9.9.9#dns.quad9.net"
        "149.112.112.112#dns.quad9.net"
        "2620:fe::fe#dns.quad9.net"
        "2620:fe::9#dns.quad9.net"
      ];
    };
  };

  # Enable bluetooth
  hardware.bluetooth.enable = true;

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;
}
