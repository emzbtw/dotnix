{pkgs, ...}: {
  # Gaming
  # Steam, wrapped with Millennium (steambrew.app) from nixpkgs
  programs.steam = {
    enable = true;
    package = pkgs.steamWithMillennium;
    extraPackages = with pkgs; [mangohud];
    extraCompatPackages = with pkgs; [proton-ge-bin];
  };

  programs.gamemode.enable = true;

  environment.systemPackages = with pkgs; [
    rusty-path-of-building
  ];
}
