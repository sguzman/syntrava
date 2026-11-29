{
  description = "Syntrava — Common Lisp workstation development environment";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      lisp = pkgs.sbcl.withPackages (ps: [ ps.fiveam ps.cffi ps.cl-gtk4 ps.cl-gtk4_dot_adw ps.sqlite ]);
      # Evaluate the high-level binding separately from the working native pilot.
      bindingLisp = pkgs.sbcl.withPackages (ps: [
        ps.cl-gtk4
        ps.cl-gtk4_dot_adw
      ]);
      bindingNative = with pkgs; [
        gtk4 libadwaita glib gobject-introspection graphene pango
        gdk-pixbuf cairo harfbuzz
      ];
      native = bindingNative ++ [ pkgs.sqlite ];
      tools = [ lisp pkgs.pkg-config pkgs.stdenv.cc pkgs.xorg-server pkgs.weston pkgs.xdotool pkgs.imagemagick ];
      libraryPath = pkgs.lib.makeLibraryPath native;
      package = pkgs.stdenvNoCC.mkDerivation {
        pname = "syntrava";
        version = "0.1.0";
        src = self;
        nativeBuildInputs = [ lisp pkgs.gobject-introspection pkgs.makeWrapper pkgs.wrapGAppsHook4 ];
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
        packages = tools ++ native ++ [ pkgs.gobject-introspection ];
        LD_LIBRARY_PATH = libraryPath;
      };
      checks.${system} = {
        release = package;
        store-tests = pkgs.runCommand "syntrava-store-tests" {
          nativeBuildInputs = [ lisp ];
          buildInputs = [ pkgs.sqlite ];
          LD_LIBRARY_PATH = libraryPath;
        } ''
          export HOME="$TMPDIR/home"
          mkdir -p "$HOME"
          cd ${self}
          sbcl --no-userinit --no-sysinit --non-interactive \
            --eval '(require :asdf)' \
            --eval '(asdf:load-asd (truename "syntrava.asd"))' \
            --eval '(asdf:test-system :syntrava/store)' \
            --eval '(asdf:test-system :syntrava/workspace-worker)' \
            --eval '(asdf:load-system :syntrava)'
          touch "$out"
        '';
        gtk-binding = pkgs.runCommand "syntrava-gtk-binding-probe" {
          nativeBuildInputs = [ bindingLisp pkgs.gobject-introspection ];
          buildInputs = bindingNative;
          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath bindingNative;
        } ''
          export HOME="$TMPDIR/home"
          mkdir -p "$HOME"
          sbcl --no-userinit --no-sysinit --non-interactive \
            --eval '(require :asdf)' \
            --eval '(sb-int:with-float-traps-masked (:divide-by-zero :invalid :overflow :underflow :inexact) (asdf:load-system :cl-gtk4) (asdf:load-system :cl-gtk4.adw))' \
            --eval '(assert (find-package :gtk))' \
            --eval '(assert (find-package :adw))' \
            --eval '(format t "SYNTRAVA_GTK_BINDINGS PASS~%")'
          touch "$out"
        '';
        environment = pkgs.runCommand "syntrava-bootstrap-environment" {
          nativeBuildInputs = [ lisp pkgs.pkg-config pkgs.gobject-introspection ];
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
