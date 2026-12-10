pkgs:
let
  inherit (pkgs) lib stdenv;
  system = stdenv.hostPlatform.system;
  artifacts = {
    aarch64-linux = { target = "linux-aarch64"; hash = "sha256-fqLUo+0dW4uTMx9yZmqr9uIZ3HPBeRqEq0/0pu+TSD0="; };
    x86_64-linux = { target = "linux-x86_64"; hash = "sha256-wneaGD2NrlGD4Io0krf8sk6V1domOGQoNlqISpwCBm0="; };
    aarch64-darwin = { target = "macos-aarch64"; hash = "sha256-QmJ8uTKNGBuAqqgvZOT0BP198S+fjHIyadcgjV6nbQk="; };
    x86_64-darwin = { target = "macos-x86_64"; hash = "sha256-4PtWoe1iCb//CCrXg0TitYR/vjEi21XfNV1bu0wqjjM="; };
  };
  artifact = artifacts.${system} or (throw "herdr-core: unsupported system ${system}");
in
{
  herdr-core = stdenv.mkDerivation rec {
    pname = "herdr-core";
    version = "0.1.23";
    src = pkgs.fetchurl {
      url = "https://releases.herdr.dev/core/${version}/herdr-core-${artifact.target}.tar.gz";
      inherit (artifact) hash;
    };
    sourceRoot = ".";
    dontStrip = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/bin"
      ${if stdenv.isDarwin then ''
        mkdir -p "$out/Applications"
        cp -R "Herdr Core.app" "$out/Applications/"
        ln -s "$out/Applications/Herdr Core.app/Contents/MacOS/herdr-core" "$out/bin/herdr-core"
      '' else ''
        install -m755 herdr-core "$out/bin/herdr-core"
      ''}
      ln -s herdr-core "$out/bin/hc"
      runHook postInstall
    '';
    meta = {
      description = "Persistent terminal and agent runtime for Herdr";
      homepage = "https://github.com/herdrdev/herdr-core";
      license = lib.licenses.asl20;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      platforms = builtins.attrNames artifacts;
      mainProgram = "herdr-core";
    };
  };
}
