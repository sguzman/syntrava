{
  description = "Syntrava — Common Lisp workstation development environment";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      lisp = pkgs.sbcl.withPackages (ps: [ ps.fiveam ps.cffi ]);
      native = with pkgs; [ gtk4 libadwaita glib sqlite ];
      tools = [ lisp pkgs.pkg-config pkgs.stdenv.cc pkgs.xorg.xorgserver ];
      libraryPath = pkgs.lib.makeLibraryPath native;
    in {
      devShells.${system}.default = pkgs.mkShell {
        packages = tools ++ native;
        LD_LIBRARY_PATH = libraryPath;
      };
      checks.${system} = {
        environment = pkgs.runCommand "syntrava-bootstrap-environment" {
          nativeBuildInputs = [ lisp pkgs.pkg-config ];
          buildInputs = native;
          LD_LIBRARY_PATH = libraryPath;
        } ''
          export HOME="$TMPDIR/home"
          mkdir -p "$HOME"
          cd ${self}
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
