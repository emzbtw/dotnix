{
  pkgs,
  inputs,
  ...
}: {
  # Gaming
  # Steam, wrapped with Millennium (steambrew.app) from upstream's flake
  nixpkgs.overlays = [inputs.millennium.overlays.default];

  programs.steam = {
    enable = true;
    package = pkgs.millennium-steam;
    extraPackages = with pkgs; [mangohud];
    extraCompatPackages = with pkgs; [proton-ge-bin];
  };

  programs.gamemode.enable = true;

  environment.systemPackages = with pkgs; [
    rusty-path-of-building
  ];
}
