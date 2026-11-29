# Development

Reference: [Common Lisp Software Philosophy at 61b1095](https://github.com/sguzman/common-lisp-software-philosophy/tree/61b10954f988b567a768e6d6fe2dfdc6be82144b). Follow its library/dependency policy, not its example application. Reuse the exact nixpkgs lock (nixos-26.05, 0dc498bfe49baeb18b0f9891e800b53bb2603193) from that reference for cache compatibility; actual substitution is not guaranteed. Its initial CI failed before building due to duplicate dynamic attributes; Syntrava uses grouped checks and independently verifies them.

## Bootstrap commands

```sh
nix develop
nom develop -c sbcl
nix flake check --no-update-lock-file -L
```

The shell supplies SBCL with FiveAM and CFFI, GTK4/Libadwaita/GLib, pkg-config, native compiler, SQLite, Xvfb. ASDF is bundled with SBCL. S1.1 introduces the first ASDF application system and SBCL saved executable. Run `nix run .#default` for the native pilot, or `nix run .#default -- --smoke` inside a graphical session for the bounded mapped-window check. CI builds the package and runs the installed executable under Xvfb. Actual CI evidence is recorded in STATE.md. Xvfb and headless Weston exercise X11 and Wayland separately; neither proves Hyprland/driver/IME parity. SBCL floating-point traps are masked only during the native GTK lifecycle to accommodate C graphics libraries. Prior trap state is restored on exit; domain/worker numerical code must retain normal Lisp error handling. If host startup still fails, compare the same pinned executable with GSK_RENDERER=cairo and record the exact error; do not modify the user's system Fontconfig files. Host font warnings are a separate compatibility concern.

## Implementation standard

Use SBCL native compilation, ASDF systems, UIOP, FiveAM, CFFI, GTK4/Libadwaita, Pango. Neovim + Vlime/Swank (local-only) is the preferred interactive editor path; SLY/Slynk is an alternative protocol. Validate pinned editor/REPL tooling before claiming support. S1.1 evaluates cl-gtk4 and cl-gtk4.adw in a separate Nix check (`nix build .#checks.x86_64-linux.gtk-binding -L`); a successful ASDF load establishes availability only, not interactive widget behavior or saved-image restore compatibility. The isolated probe passed at 79f8cc2; S1.2 adopts the pinned high-level bindings and ASDF PROGRAM-OP so UIOP/GIR restore hooks run. The CFFI pilot remains recoverable in git at 18ee04c. New installed executable behavior and native fixture interactions must pass CI before claiming parity. Prefer standard CL and small packages, Bordeaux Threads if needed; use SBCL threads carefully. Candidates: cl-gtk4, Yason/Jonathan, cl-sqlite, Dexador, Babel, local-time, Ironclad. Select exactly one per responsibility in the relevant phase and validate license/API/closure. No implicit global Quicklisp. Nixpkgs first, pinned source derivation second; ocicl or Qlot only for exploration and exact pins if missing; no dual resolver or network fetch during sandboxed builds. Bind native libraries via explicit store paths. Keep FASLs in local ignored cache; no incompatible architecture/compiler cache reuse.

Interactive loop: load system in local REPL, edit/evaluate definition, inspect state, run targeted FiveAM; fresh SBCL --no-userinit --no-sysinit and ASDF test-system for CI. No mutable image state assumed by releases. Add package build and installed executable smoke when application exists; later Xvfb GUI test and actual Wayland QA. Compiler warnings treated explicitly, no blanket suppression. Keep lock unchanged in CI; prefer nom for local progress. Linux x86_64 first; other platforms separate validation.

## Privacy and release

Private local state under XDG_STATE_HOME/syntrava; configs under XDG_CONFIG_HOME/syntrava; cache under XDG_CACHE_HOME/syntrava. Use disposable synthetic fixtures, no real creds or transcripts in repo. No app data migration until explicit preview/approval. S0 is complete; S1 is authorized. Keep implementation within the active slice.

## Native visual evidence

Run `nix develop -c bash scripts/capture-workspace.sh qa-screenshots` to capture the installed fixture on an isolated Xvfb display; no existing user window or XDG data is accessed. The script builds the pinned package, checks screenshot dimensions and nonblank color count, and terminates only its own fixture processes. CI uploads PNGs and logs as `native-workspace-screenshots`. No screenshot is committed automatically. Review actual rendering, not just a passing guard.
