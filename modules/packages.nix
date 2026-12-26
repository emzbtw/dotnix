{
  pkgs,
  lib,
  inputs,
  ...
}: let
  # rpiv-voice's prebuilt native binaries (mic capture, sherpa-onnx) need
  # ALSA and libstdc++ on LD_LIBRARY_PATH to dlopen on NixOS.
  pi-voice = pkgs.symlinkJoin {
    name = "pi-coding-agent-voice";
    paths = [pkgs.pi-coding-agent];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/pi \
        --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          pkgs.alsa-lib
          pkgs.stdenv.cc.cc.lib
        ]
      }
    '';
  };
in {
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
    pi-voice
    (removeAttrs (python3.withPackages (ps: [ps.pillow])) ["doc"]) # pillow for noctalia's brave-origin template; docs build broken, nixpkgs#607229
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
