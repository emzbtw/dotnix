{
  pkgs,
  lib,
  ...
}: {
  # Gaming
  # Steam
  programs.steam = {
    enable = true;
    extraPackages = with pkgs; [mangohud];
    extraCompatPackages = with pkgs; [proton-ge-bin];
  };

  programs.gamemode.enable = true;

  environment.systemPackages = with pkgs; [
    # nixpkgs 1605db93f0 adds aws-lc and zstd for cargoSetupHook's system-libs
    # change, but hasn't reached nixos-unstable yet. Adds only the missing ones,
    # so this is a no-op (and a cache hit) once it has. Drop after that.
    (rusty-path-of-building.overrideAttrs (old: {
      buildInputs = old.buildInputs ++ lib.filter (p: !lib.elem p old.buildInputs) [aws-lc zstd];
    }))
  ];
}
