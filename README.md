# Syntrava

**A native, local-first workstation for AI-assisted projects.**

Syntrava is a Common Lisp-first desktop application designed around durable conversations, clear project organization, deliberate execution and supervised collaboration. It is a clean-slate successor to Chatarium, informed by its verified behavior rather than a line-by-line port.

## Development

Linux is the first target. The pinned Nix environment supplies SBCL, ASDF, FiveAM, CFFI and native GTK4/Libadwaita libraries.

```sh
nix develop
nix flake check --no-update-lock-file
nix run .#default
```

Syntrava is in early native desktop development. The first executable is a minimal GTK/Libadwaita pilot; workspace features are not yet implemented.

## Project documentation

- [Roadmap](docs/ROADMAP.md) — phased delivery and acceptance gates.
- [Architecture](docs/ARCHITECTURE.md) — ownership, modules and data contracts.
- [Migration inventory](docs/MIGRATION.md) — what to retain, redesign or retire.
- [Interface design](docs/UX.md) — product layout and visual acceptance.
- [Integrations](docs/INTEGRATIONS.md) — provider, OpenViking, tools and coordination plans.
- [Development](docs/DEVELOPMENT.md) — Nix and Lisp workflow.
- [State](STATE.md) — current work and verification evidence.

Syntrava is independent of any model provider. Live services must be used through authorized interfaces and within their applicable limits.

[MIT License](LICENSE).
