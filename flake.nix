{
  description = "Syntrava — Common Lisp workstation development environment";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      lisp = pkgs.sbcl.withPackages (ps: [ ps.fiveam ps.cffi ]);
      native = with pkgs; [ gtk4 libadwaita glib sqlite ];
      tools = [ lisp pkgs.pkg-config pkgs.stdenv.cc pkgs.xorg-server pkgs.weston pkgs.dbus ];
      libraryPath = pkgs.lib.makeLibraryPath native;
      package = pkgs.stdenvNoCC.mkDerivation {
        pname = "syntrava";
        version = "0.1.0";
        src = self;
        nativeBuildInputs = [ lisp pkgs.makeWrapper pkgs.wrapGAppsHook4 ];
        buildInputs = native;
        dontStrip = true;
        dontPatchELF = true;
        buildPhase = ''
          export HOME="$TMPDIR/home"
          mkdir -p "$HOME"
          export SYNTRAVA_OUTPUT="$PWD/syntrava"
          sbcl --no-userinit --no-sysinit --script scripts/build.lisp
        '';
        installPhase = ''
          mkdir -p "$out/bin" "$out/libexec"
          install -m755 syntrava "$out/libexec/syntrava"
          makeWrapper "$out/libexec/syntrava" "$out/bin/syntrava" \
            --prefix LD_LIBRARY_PATH : "${libraryPath}"
        '';
      };
    in {
      packages.${system}.default = package;
      apps.${system}.default = {
        type = "app";
        program = "${package}/bin/syntrava";
      };
      devShells.${system}.default = pkgs.mkShell {
        packages = tools ++ native;
        LD_LIBRARY_PATH = libraryPath;
      };
      checks.${system} = {
        release = package;
        environment = pkgs.runCommand "syntrava-bootstrap-environment" {
          nativeBuildInputs = [ lisp pkgs.pkg-config ];
          buildInputs = native;
          LD_LIBRARY_PATH = libraryPath;
        } ''
          export HOME="$TMPDIR/home"
          mkdir -p "$HOME"
          cd ${self}
          echo "Pinned nixpkgs cl-gtk4 package available: ${if pkgs.sbcl.pkgs ? cl-gtk4 then "yes" else "no"}"
          pkg-config --modversion gtk4 libadwaita-1 glib-2.0 sqlite3
          sbcl --no-userinit --no-sysinit --non-interactive \
            --eval '(require :asdf)' \
            --eval '(asdf:load-system :fiveam)' \
            --eval '(asdf:load-system :cffi)' \
            --eval '(asdf:load-asd (truename "syntrava.asd"))' \
            --eval '(assert (asdf:find-system :syntrava))'
          touch "$out"
        '';
      };
    };
}
