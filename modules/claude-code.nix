{pkgs, ...}: let
  # nixpkgs' claude-code with a newer release manifest, so updates don't wait
  # on nixpkgs. Updates: `just update-claude-code [version]` downloads the
  # release manifest, verifies its .sig against keys/claude-code.asc (pinned
  # fingerprint 31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE), and bumps
  # `version` and `checksum`.
  claude-code = pkgs.claude-code.override {
    manifest = {
      version = "2.1.355";
      platforms.linux-x64 = {
        binary = "claude.zst";
        checksum = "e0e4c62c5d9c9ae6b8c66104ab3dedca89d8b702fddd21a219a44e4a57a18426";
      };
    };
  };
in {
  environment.systemPackages = [claude-code];
}
