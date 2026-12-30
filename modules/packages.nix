{
  pkgs,
  inputs,
  ...
}: {
  # Install firefox.
  programs.firefox.enable = true;

  # Screen recorder (NVENC).
  programs.gpu-screen-recorder.enable = true;

  # Stable path for herdr-core's agent skill, linked from ~/.agents/skills.
  environment.pathsToLink = ["/share/skills"];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    age
    gcc
    imv
    nvd
    mpv
    sops
    gh
    sox
    btop
    just
    nixd
    herdr-core
    herdr-desktop
    ffmpeg
    stylua
    gnumake
    ddcutil
    equibop
    brave-origin
    hunspell
    nautilus
    ffmpegthumbnailer
    obsidian
    alejandra
    inputs.nixpkgs-mcp-nixos.legacyPackages.${pkgs.stdenv.hostPlatform.system}.mcp-nixos
    stress-ng
    libnotify
    zed-editor
    unigine-heaven
    pi-coding-agent
    (python3.withPackages (ps: [ps.pillow])) # pillow for noctalia's brave-origin template
    nodejs
    playerctl
    hyphenDicts.en_GB
    libreoffice-qt-stable
    nvtop
    hunspellDicts.en_GB-ise
    vial
  ];

  nixpkgs.config.permittedInsecurePackages = [
  ];
}
