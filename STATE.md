# State

## S0 — architecture and environment bootstrap (complete)

Principal decision 2026-11-29: independent Common Lisp implementation, preserve working product ideas and test lessons from Chatarium, plan unfinished OpenViking and agent coordination, clean native interface, no application code before bootstrap.

- [x] Establish independent product scope and phase gates.
- [x] Document migration dispositions, architecture, UX, integrations and development policy.
- [x] Author Nix environment, exact reference lock, ASDF metadata and environment-only CI.
- [x] Verified all 14 changed files by exact readback and initial environment CI.
- [x] Review open design decisions; assign owners/gates and define the first implementation slice.
- [x] Final repository audit: all 8 local documentation links resolve, exact reference lock matches, no application source files, metadata-only ASDF system.

Sources: Chatarium main ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f; Common Lisp philosophy main 61b10954f988b567a768e6d6fe2dfdc6be82144b. Source claims are evidence about the old project, not proof of Syntrava parity.

Reference philosophy CI run 46288793423 failed with duplicate dynamic x86_64-linux attribute definition; its GTK smoke and package verification did not run. Syntrava uses a grouped check attribute and the exact same lock. [Bootstrap checks](https://github.com/sguzman/syntrava/actions/runs/46293206001) passed at d1a823bb0c56aa08f5d73340ca9fa1250bb06c51: flake check, clean SBCL ASDF/FiveAM/CFFI loading and metadata, development shell, native pkg-config dependencies and unchanged lock. Runner logs confirm SBCL 2.6.4, GTK4 4.22.5, Libadwaita 1.9.4, GLib 2.88.3 and SQLite 3.53.3. GTK libraries were substituted from cache.nixos.org. GTK binding/runtime and Wayland QA are not established; S1 must test them. No application source, executable, migration of private data or live integration exists.

Final review: [second bootstrap CI](https://github.com/sguzman/syntrava/actions/runs/46293306672) passed at 3c6df97cb550f5021441040286f446ac40467e04. Planning and environment bootstrap accepted; S0 is complete. GTK bindings/rendering, package executable, persistence crash behavior and live integration remain future gates, not bootstrap failures.

## S1 — native vertical slice (active)

Principal explicitly authorized application development on 2026-11-29. The bounded implementation sequence is in [roadmap](docs/ROADMAP.md#s1-handoff).

- S1.1: first minimal native Libadwaita application, ASDF system, SBCL saved executable, Nix package and installed-window Xvfb smoke implemented. [Initial native CI](https://github.com/sguzman/syntrava/actions/runs/46293803019) passed at d5c5abf3abd0d6758f3e1e76e45e566d1e06d3ff, including actual X11 mapping at 950x630 and pinned cl-gtk4 package availability. On the principal's EndeavourOS/Hyprland workstation, the installed executable built successfully but failed with a native DIVISION-BY-ZERO condition on startup; Fontconfig also warned about host config syntax. Suspect SBCL floating-point traps interacting with GTK/GSK or graphics drivers; root cause is not proven. Scoped trap masking added around native lifecycle and headless Weston Wayland smoke added to CI; [Repair CI](https://github.com/sguzman/syntrava/actions/runs/46295157982) at 5a38eff passed package, shell and X11 window mapping. Weston started, but the Wayland test failed before app launch: Nix D-Bus daemon could not open /etc/dbus-1/session.conf. CI now explicitly uses the Ubuntu runner session bus binaries, disables accessibility only in the disposable Wayland smoke environment, and retains the pinned app and compositor. No runtime behavior changed in this harness correction. [Dual-backend CI](https://github.com/sguzman/syntrava/actions/runs/46295499877) passed at 18ee04ce683a1f05d1e7d0b4fcc87a73ac51fd41: X11 mapped 950x630, headless Weston/Wayland mapped 960x640, lock unchanged. Principal's actual Hyprland startup remains unverified, so the original crash is not declared fixed on that host. A separate pinned Nix GTK/Libadwaita high-level ASDF load probe is added to determine binding viability before S1.2, without changing the existing app executable. [First binding probe](https://github.com/sguzman/syntrava/actions/runs/46295742767) loaded cl-gtk4 but failed to locate cl-gtk4.adw. Inspection of pinned [Nixpkgs Lisp package definitions](https://github.com/NixOS/nixpkgs/blob/0dc498bfe49baeb18b0f9891e800b53bb2603193/pkgs/development/lisp-modules/packages.nix) confirms the separately compiled Libadwaita package is named cl-gtk4_dot_adw, using the same source revision ff60e3495cdbba5c09d0bb8aa49f3184cc060c8e as cl-gtk4. Require that exact package in the isolated probe; CI pending. No new dependencies outside the existing lock and no production executable changes. High-level binding choice remains open before workspace implementation. Host Fontconfig is unchanged.
- S1.2–S1.4: pending.
- No project data, provider connections, tools, OpenViking or coordination implementation yet. No real Wayland QA performed.
