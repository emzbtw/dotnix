{pkgs, ...}: let
  # nixpkgs' antigravity-cli with a newer release, so updates don't wait on
  # nixpkgs. Updates: `just update-antigravity-cli [version]` bumps `version`,
  # `url` and `sha512` from Google's release manifest, which is not signed.
  antigravity-cli = pkgs.antigravity-cli.overrideAttrs {
    version = "1.6.8";
    src = pkgs.fetchurl {
      url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.6.8-5104490874011648/linux-x64/cli_linux_x64.tar.gz";
      sha512 = "cde29f1f82446ac01e7b12a69a7e4260bda733bfceb60c442750953997e88cc65f99a7671895e3d0211e48576f330ea41090e0efd73b7bef4b01c5fac179bf2f";
    };
  };
in {
  environment.systemPackages = [antigravity-cli];
}
