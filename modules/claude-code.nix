{pkgs, ...}: let
  # nixpkgs' claude-code with a newer release manifest, so updates don't wait
  # on nixpkgs. Updates: `just update-claude-code [version]` downloads the
  # release manifest, verifies its .sig against keys/claude-code.asc (pinned
  # fingerprint 31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE), and bumps
  # `version` and `checksum`.
  claude-code = pkgs.claude-code.override {
    manifest = {
      version = "2.1.358";
      platforms.linux-x64 = {
        binary = "claude.zst";
        checksum = "b6c7bb2d1f4e027908d26d995486368c4e28b394a9f2534d3dadfbc1660b3612";
      };
    };
  };
in {
  environment.systemPackages = [claude-code];
}
