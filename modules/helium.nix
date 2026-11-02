{
  pkgs,
  lib,
  ...
}: let
  # Chromium dlopens GL, VA-API, Vulkan, libpci and pulse, so these go on
  # both the rpath and LD_LIBRARY_PATH, not just the NEEDED entries.
  deps = with pkgs; [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    gtk4
    libdrm
    libx11
    libGL
    libxkbcommon
    libxscrnsaver
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxshmfence
    libxtst
    libuuid
    libgbm
    nspr
    nss
    pango
    pciutils
    pipewire
    udev
    wayland
    libxcb
    zlib
    snappy
    speechd-minimal
    libkrb5
    vulkan-loader
    qt6.qtbase
    libpulseaudio
    libva
  ];

  rpath = lib.makeLibraryPath deps + ":" + lib.makeSearchPathOutput "lib" "lib64" deps;

  # Upstream Linux binary tarball, wrapped the way nixpkgs wraps Brave
  # (pkgs/applications/networking/browsers/brave/make-brave.nix).
  # Updates: bump `version`, download the tarball and its .asc, check it with
  # `gpg --verify` against the key in the helium-linux README
  # (BE67 7C19 89D3 5EAB 2C5F 26C9 3516 01AD 01D6 378E), then replace `hash`
  # with `nix hash file --sri <tarball>`.
  helium = pkgs.stdenv.mkDerivation rec {
    pname = "helium";
    version = "0.20.3.1";

    src = pkgs.fetchurl {
      url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-x86_64_linux.tar.xz";
      hash = "sha256-N1nqTpW/TvSgpkd+PXNXaw8DkG8ugDVydb/Gysr7X6w=";
    };

    dontConfigure = true;
    dontBuild = true;
    dontPatchELF = true;
    doInstallCheck = true;

    nativeBuildInputs = with pkgs; [
      (wrapGAppsHook3.override {makeWrapper = makeShellWrapper;})
    ];

    buildInputs = with pkgs; [
      glib
      gsettings-desktop-schemas
      gtk3
      gtk4
      adwaita-icon-theme
    ];

    installPhase = ''
      runHook preInstall

      mkdir -p $out/bin $out/opt $out/share/applications $out/share/icons/hicolor/256x256/apps
      cp -R . $out/opt/helium

      # Same as Brave: the Nix wrapper sets CHROME_WRAPPER, so the upstream
      # script must not overwrite it with its own store path.
      substituteInPlace $out/opt/helium/helium-wrapper \
        --replace-fail 'CHROME_WRAPPER' 'WRAPPER' \
        --replace-fail 'CHROME_VERSION_EXTRA="custom"' 'CHROME_VERSION_EXTRA="nix"'
      ln -s $out/opt/helium/helium-wrapper $out/bin/helium

      for exe in $out/opt/helium/{helium,helium_crashpad_handler}; do
        patchelf \
          --set-interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" \
          --set-rpath "${rpath}" $exe
      done

      mv $out/opt/helium/helium.desktop $out/share/applications/helium.desktop
      substituteInPlace $out/share/applications/helium.desktop \
        --replace-fail 'Exec=helium' "Exec=$out/bin/helium"
      ln -s $out/opt/helium/product_logo_256.png $out/share/icons/hicolor/256x256/apps/helium.png

      # ANGLE loads this copy by absolute path; the NixOS-patched loader finds
      # ICDs under /run/opengl-driver, the bundled one does not.
      rm $out/opt/helium/libvulkan.so.1
      ln -s ${lib.getLib pkgs.vulkan-loader}/lib/libvulkan.so.1 $out/opt/helium/libvulkan.so.1

      runHook postInstall
    '';

    preFixup = ''
      gappsWrapperArgs+=(
        --prefix LD_LIBRARY_PATH : ${rpath}
        --suffix PATH : ${lib.makeBinPath [pkgs.xdg-utils pkgs.coreutils]}
        --set CHROME_WRAPPER ${pname}
        --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto}}"
      )
    '';

    installCheckPhase = ''
      # Bypass the upstream wrapper, which hides errors
      $out/opt/helium/helium --version
    '';

    meta = {
      description = "Chromium-based web browser from imput";
      homepage = "https://helium.computer";
      license = lib.licenses.gpl3Only;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = ["x86_64-linux"];
      mainProgram = "helium";
    };
  };
in {
  environment.systemPackages = [helium];
}
