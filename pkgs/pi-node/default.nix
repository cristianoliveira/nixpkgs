{ pkgs ? import <nixpkgs> { }, ... }: {
  pi-node =
    let
      version = "1.12.0";

      # Upstream does not check in packages/ai/src/providers/data (gitignored) and
      # build:offline fails without it. The npm tarball of @earendil-works/pi-ai is
      # immutable and ships the exact dist/providers/data upstream built this
      # release with, so we copy it in instead of regenerating from live APIs.
      # Bump this hash together with version.
      modelDataTarball = pkgs.fetchurl {
        url = "https://registry.npmjs.org/@earendil-works/pi-ai/-/pi-ai-${version}.tgz";
        hash = "sha256-3qgR1nWpa3LXD3V+3Vzp/dV8MUt/qiAqxXDSZFMonAM=";
      };
    in
    pkgs.buildNpmPackage rec {
      pname = "pi";
      inherit version;

      src = pkgs.fetchFromGitHub {
        owner = "earendil-works";
        repo = "pi";
        # Pin the commit referenced by the v1.12.0 release tag.
        rev = "145f6b3a1f9239e82e587ad60a17290227ae1b55";
        hash = "sha256-ivbJVyL22LtbPofPM7DuOa0G54Vq6iHL6gAtwnRBVfk=";
      };

      npmDepsHash = "sha256-JWqS+tRJQpaG5Jnb2+8ECpWKoDSmLWl4WOYA3ngzqqQ=";
      npmBuildScript = "build:offline";

      nativeBuildInputs = [
        pkgs.gnutar
        pkgs.makeWrapper
        pkgs.node-gyp
        pkgs.pkg-config
        pkgs.python3
      ];

      buildInputs = [
        pkgs.cairo
        pkgs.giflib
        pkgs.libjpeg
        pkgs.libpng
        pkgs.librsvg
        pkgs.pango
        pkgs.pixman
      ];

      postPatch = ''
        # Restore the gitignored model data this release was built with upstream.
        # check:model-data inside build:offline verifies the manifest hashes.
        tar -xzf ${modelDataTarball} --strip-components=3 -C packages/ai/src/providers package/dist/providers/data
      '';

      installPhase = ''
        runHook preInstall
        mkdir -p $out/lib/pi $out/bin
        # Keep workspace targets so npm's app symlinks remain valid.
        cp -r packages apps node_modules package.json README.md LICENSE $out/lib/pi/
        makeWrapper ${pkgs.nodejs}/bin/node $out/bin/pi \
          --add-flags $out/lib/pi/packages/coding-agent/dist/cli.js \
          --set PI_PACKAGE_DIR $out/lib/pi/packages/coding-agent
        ln -s $out/bin/pi $out/bin/pi-node
        runHook postInstall
      '';

      meta = with pkgs.lib; {
        description = "Pi AI coding assistant built from source and run with Node";
        homepage = "https://github.com/earendil-works/pi";
        license = licenses.mit;
        platforms = platforms.linux;
        maintainers = [ ];
        mainProgram = "pi";
      };
    };
}
