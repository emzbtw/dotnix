{
  pkgs,
  inputs,
  ...
}: {
  # Install fish shell
  programs.fish.enable = true;

  # Install bat
  programs.bat = {
    enable = true;
    settings = {
      style = "header,grid,snip";
    };
  };

  # Install zoxide
  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  # Shell extension that manages your environment
  programs.direnv = {
    enable = true;
    silent = true;
  };

  # Install nh the yet-another-nix-helper
  programs.nh = {
    enable = true;
    clean.enable = true;
    clean.extraArgs = "--keep-since 4d --keep 3 --no-direnv";
    flake = "/home/emz/nixos";
  };

  # Install comma, runs software without installing it
  programs.nix-index-database.comma.enable = true;
  programs.nix-index.package = inputs.nix-index-database.packages.${pkgs.stdenv.hostPlatform.system}.nix-index-with-small-db;

  environment.systemPackages = with pkgs; [
    fd
    jq
    git
    fzf
    dig
    eza
    zip
    cava
    wget
    yazi
    kitty
    procs
    unzip
    cliamp
    hwinfo
    yt-dlp
    ripgrep
    tcpdump
    tealdeer
    starship
    fastfetch
    # concord 2.7.0's btls-sys runs `git apply` on its bundled BoringSSL, but
    # nix/package.nix doesn't provide git. Drop once fixed upstream.
    (inputs.concord.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      nativeBuildInputs = old.nativeBuildInputs ++ [pkgs.git];
      cargoArtifacts = old.cargoArtifacts.overrideAttrs (o: {
        nativeBuildInputs = o.nativeBuildInputs ++ [pkgs.git];
      });
    }))
    wl-clipboard
    proton-vpn-cli
    translate-shell
  ];
}
