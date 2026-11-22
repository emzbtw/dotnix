{
  inputs,
  pkgs,
  ...
}: let
  upstream = inputs.voxtype.packages.${pkgs.stdenv.hostPlatform.system};
  # nixpkgs' cargoSetupHook makes rusqlite and onig_sys link the system
  # libraries (44cddf92c4), but voxtype's flake doesn't list them.
  # Drop once fixed upstream.
  withLibs = libs: pkg:
    pkg.overrideAttrs (old: {
      buildInputs = old.buildInputs ++ libs;
    });
  # Upstream's fat LTO OOMs the 1.3.1 build here; thin LTO fits.
  lowMemLto = pkg:
    pkg.overrideAttrs {
      CARGO_PROFILE_RELEASE_LTO = "thin";
      CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "16";
    };
  voxtype = {
    onnx = upstream.onnx.overrideAttrs {
      paths = [(lowMemLto (withLibs [pkgs.sqlite pkgs.oniguruma] upstream.voxtype-onnx-unwrapped))];
    };
    osd-native = withLibs [pkgs.sqlite] upstream.osd-native;
  };
in {
  environment.systemPackages = [voxtype.onnx voxtype.osd-native];

  systemd.user.services.voxtype = {
    description = "Voxtype voice-to-text daemon";
    partOf = ["graphical-session.target"];
    after = ["graphical-session.target"];
    wantedBy = ["graphical-session.target"];
    path = [voxtype.osd-native pkgs.which];
    environment.RUST_LOG = "voxtype=info,voxtype::daemon=warn,voxtype::transcribe=warn,warn";
    environment.VOXTYPE_TRAY_ENABLED = "false";
    serviceConfig = {
      ExecStart = "${voxtype.onnx}/bin/voxtype daemon";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
