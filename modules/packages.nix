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

  # Screen recorder (NVENC). ffmpeg_8: gsr wrongly rejects FFmpeg 9 on legacy_580 (NVENC API 13.0).
  programs.gpu-screen-recorder = {
    enable = true;
    package = pkgs.gpu-screen-recorder.override {ffmpeg = pkgs.ffmpeg_8;};
  };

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
    herdr
    ffmpeg
    stylua
    gnumake
    ddcutil
    equibop
    chromium
    hunspell
    nautilus
    ffmpegthumbnailer
    obsidian
    alejandra
    inputs.nixpkgs-mcp-nixos.legacyPackages.${pkgs.stdenv.hostPlatform.system}.mcp-nixos
    stress-ng
    libnotify
    zed-editor
    claude-code
    unigine-heaven
    pi-voice
    python3
    nodejs
    playerctl
    hyphenDicts.en_GB
    libreoffice-qt-stable
    nvtopPackages.nvidia
    hunspellDicts.en_GB-ise
    vial
  ];

  nixpkgs.config.permittedInsecurePackages = [
  ];
}
