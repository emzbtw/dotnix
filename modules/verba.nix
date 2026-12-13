{
  config,
  inputs,
  pkgs,
  ...
}: let
  verba = inputs.verba.packages.${pkgs.stdenv.hostPlatform.system}.default;
in {
  # On PATH for the compositor's `spawn verba toggle`.
  environment.systemPackages = [verba];

  systemd.user.services.verba = let
    umbriel = config.programs.umbriel.package;
  in {
    description = "verba dictation daemon";
    after = ["graphical-session.target"];
    partOf = ["graphical-session.target"];
    wantedBy = ["graphical-session.target"];
    # NixOS gives user services a fixed PATH; the Esc override runs umbriel config set/unset.
    path = [umbriel];
    serviceConfig = {
      ExecStart = "${verba}/bin/verba daemon";
      Restart = "on-failure";
      # A stop while recording leaves the Esc override set.
      ExecStopPost = "-${umbriel}/bin/umbriel config unset keybinds.Escape";
    };
  };
}
