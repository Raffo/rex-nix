{
  pkgs ? import <nixpkgs> {
    config.allowUnfreePredicate = pkg: (pkg.pname or null) == "rex";
  },
}:

let
  inherit (pkgs) lib stdenv;
  inherit (stdenv) hostPlatform;
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  source = sources.systems.${hostPlatform.system}
    or (throw "Rex is not available for ${hostPlatform.system}");
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "rex";
  inherit (sources) version;

  src = pkgs.fetchurl { inherit (source) url sha256; };
  sourceRoot = ".";
  nativeBuildInputs = lib.optional hostPlatform.isLinux pkgs.patchelf
    ++ lib.optional (lib.hasSuffix ".zip" source.url) pkgs.unzip;

  # Keep the macOS binary signature and the Linux PAM runtime search path intact.
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 rex "$out/bin/rex"
    ln -s rex "$out/bin/rex-open"
    # Install both ncurses directory layouts (character and hex).
    for name in x/xterm-rex 78/xterm-rex r/rex 72/rex; do
      install -Dm644 ${./assets/xterm-rex.bin} "$out/share/terminfo/$name"
    done
    install -Dm644 ${./assets/50-rex.conf} "$out/share/rex/ssh_config.d/50-rex.conf"
    runHook postInstall
  '';

  postInstall = lib.optionalString hostPlatform.isLinux ''
    # Rex loads PAM at runtime. Set the RPATH first to avoid damaging the ELF
    # layout with patchelf 0.19 (NixOS/patchelf#674).
    patchelf --set-rpath '${lib.getLib pkgs.glibc}/lib:${lib.getLib pkgs.pam}/lib' "$out/bin/rex"
    patchelf --set-interpreter "$(cat ${stdenv.cc}/nix-support/dynamic-linker)" "$out/bin/rex"
  '';

  doInstallCheck = stdenv.buildPlatform.canExecute hostPlatform;
  nativeInstallCheckInputs = [ pkgs.ncurses ];
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR"
    "$out/bin/rex" --help >/dev/null
    test "$(readlink "$out/bin/rex-open")" = rex
    for name in xterm-rex rex; do
      infocmp -A "$out/share/terminfo" "$name" >/dev/null
    done
    grep -q '^Match exec' "$out/share/rex/ssh_config.d/50-rex.conf"
  '' + lib.optionalString hostPlatform.isLinux ''
    patchelf --print-rpath "$out/bin/rex" | tr : '\n' | grep -Fx '${lib.getLib pkgs.pam}/lib'
  '' + ''
    runHook postInstallCheck
  '';

  meta = {
    description = "The multiplexer for all work";
    homepage = "https://superlogical.com";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames sources.systems;
    mainProgram = "rex";
  };
}
