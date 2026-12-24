{
  pkgs,
  inputs,
  ...
}: {
  environment.systemPackages = [
    inputs.exile-hub.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
