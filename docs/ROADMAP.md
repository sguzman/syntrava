# Roadmap and acceptance

Each phase has a bounded outcome. Status refers to Syntrava, never to old Chatarium test results. Progress is counted only after evidence. Phases can be split into smaller commits; do not add unrelated campaigns to prolong delivery.

| Phase | Status | Deliverable and exit gate |
|---|---|---|
| S0 Bootstrap | Complete | Product charter, source-based inventory, UX, architecture, integration plans, pinned Nix dev shell and green environment CI and final planning audit. S1 requires explicit principal approval before app code. |
| S1 Native vertical slice | Ready; awaiting approval | GTK4/Libadwaita window, workspace rail, reader, composer, local project/session creation and draft save/reopen. Mock conversation fixture; no live requests. Wayland/IME/Unicode, resize and clean build smoke. |
| S2 Durable history | Planned | Versioned authoritative journal, replay, disposable crash fixtures, independent read/search projection, complete local export and explicit read-only Chatarium import preview. Restart preserves drafts/history; corrupt/foreign records handled explicitly. |
| S3 Manual inference | Planned | Authorized provider contract, mock text stream/cancellation and errors; exact send-time snapshot, one durable dispatch identity, completion/failure/unknown recovery, capability-aware model selection, no implicit resend. Real smoke only when authorized. |
| S4 Workstation workflow | Planned | Project templates, searchable overview, attention annotations, status/elapsed/activity, local checkpoints and reviewable successor preparation, bounded UTF-8 context, clipboard-to-text and files, notifications. UI and restart tests; no automatic send. |
| S5 Memory / OpenViking | Planned | Scoped opt-in checkpoint indexing, private outbox, exact verification, read-only uncertain-write reconciliation, recall provenance and revocation. Synthetic first; actual disposable localhost service smoke and restart/recall required before live-complete claim. |
| S6 Tools / trust | Planned | MCP capability discovery and exact operation approval, sandbox and output bounds, explicit context admission, durable outcomes, denial/revocation/timeout/crash fixtures. No default unrestricted host shell. |
| S7 Supervised coordination | Planned | Director/worker topology, role/edge permissions, queued messages, approval/revocation, per-worker durable inbox and result handoff; explicit human sends; full two-worker synthetic journey then separately authorized integration QA. |
| S8 Integrated release | Planned | Multi-project local journey with explicit sends, pause/restart, tools/memory/coordination, failed dispatch, checkpoint successor, export and recovery. UX QA at normal/narrow sizes; clean package and measured resource budgets; document remaining live gates. |

## Order and rationale

A small real desktop precedes sophisticated subsystems. Storage and reducer tests precede live transport. Memory depends on durable history and provenance; tools precede coordination authority. S5 and S6 may proceed independently after S4, but both are prerequisites for integrated agent workflow. Do not attempt website parity, distributed orchestration, background inference or a Rust port as part of this roadmap.

## Acceptance discipline

- Every vertical slice gets a minimal functional demonstration and explicit negative tests. No screenshot/mockup is a substitute for actual rendered GUI evidence.
- Baselines: clean and warm build times, process startup/RSS, p95 input-to-paint and search latency, durable writer latency under read load, long transcript scrolling and restart/replay. Measure on a fixed fixture and machine; set gates from measured baseline before optimizing. Initial targets for evaluation (not achieved): 60 fps interaction when idle, p95 local input response below 50 ms, no render-thread network/disk operation; measure 1k/10k/100k-message fixtures.
- Record manual QA results and actual CI run/commit IDs in STATE.md or a focused evidence document. No private fixtures. Treat live compatibility, binding maturity and host setup as unverified until measured.
- A completed phase does not authorize new functionality. S0 is explicitly separated from implementation.

## S1 handoff

After explicit implementation approval, execute these bounded slices in order:

| Slice | Scope | Acceptance evidence |
|---|---|---|
| S1.1 Binding and packaging pilot | Validate pinned cl-gtk4/Libadwaita binding; use narrow CFFI only if required. Establish ASDF clean load, native launcher and a minimal window. | Fresh SBCL, Nix-built launch, Xvfb actual window smoke; record dependency pins and rationale. |
| S1.2 Workspace shell | Resizable project/session rail, reader and composer; fixture transcript, system light/dark support. | Actual normal/narrow screenshots, no clipped controls, focus and selectable Unicode text. |
| S1.3 Local workspace state | Create/select/rename projects and sessions, preserve exact draft and selected identity across restart. A small versioned local store behind the eventual writer contract; no independent permanent history model. | FiveAM isolation/restart and error fixtures; visible failure on persistence error. |
| S1.4 Interaction and package QA | Keyboard navigation, IME, Unicode, resize, launch and clean shutdown; establish startup/RSS/input baseline. | CI evidence plus batched real Wayland visual/input review, documented gaps. |

Do not implement provider transport, tool dispatch, memory indexing, coordination, full archive import or a generic orchestration framework in S1. Send may only record a local synthetic interaction; label mock data clearly. No private data or credentials. S2 replaces or evolves the small S1 state store under a documented compatibility test, not a second competing source of truth.
