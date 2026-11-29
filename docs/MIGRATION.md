# Migration: retain behavior, not baggage

Reference baseline: [Chatarium ccc6ea0](https://github.com/sguzman/chatarium/tree/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f). This is a feature/contract audit, not a full line-by-line source audit. Reuse sanitized fixtures, design lessons and compatible identifiers; do not copy the old application architecture wholesale.

| Feature / subsystem | Disposition | Old-project evidence and Syntrava gate |
|---|---|---|
| Local conversation journal, isolation, recovery | Retain contract | Typed authored commits and replay; [reliability](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/RELIABILITY.md). S2 golden parity and crash tests. |
| Native archive/search/export | Retain, simplify | Independent background index and local projection; [search CI](https://github.com/sguzman/chatarium/actions/runs/46213114461). S2 benchmark and explicit import. |
| Project/session rail and overview | Retain UX intent, redesign | [Visual QA](https://github.com/sguzman/chatarium/actions/runs/46274805081), responsive bounds at 1220/930 px and attention edit/restart. New GTK view, not egui code. |
| Attention states, observed request status | Retain | Explicit input/QA separate from real delivery. Never infer remote success from silence. S3/S4 synthetic lifecycle. |
| Instructions/templates and immutable Send snapshot | Retain | [C3 CI](https://github.com/sguzman/chatarium/actions/runs/46282459069), matching IDs and journal reopen. S3/S4 tests preserve exact settings. |
| Local checkpoint/successor | Finish, simplify | C4 storage/restart passed [CI](https://github.com/sguzman/chatarium/actions/runs/46285882554); provenance change ccc6ea0 was committed but not independently verified in this audit. Native editor and full workflow unfinished. S4 review and manual Send only. |
| Clipboard/file attachment and text fallback | Retain intent | Old typed attachment envelope exists; complete C5 acceptance not reached. S4 byte/MIME bounds, explicit capability and fallback review. |
| OpenViking | Rebuild scoped integration | Old local lifecycle/outbox and verified-read code documented; live host acceptance incomplete. S5 is a real release gate, not a checkbox. |
| MCP tools and local shell | Redesign trust | Old stdio isolation and audit fixtures useful. Old default automatic unsandboxed host shell is rejected. S6 deny-by-default and explicit review. |
| Director/worker coordination | Finish with simpler model | Old topology and directed authority implemented; end-to-end supervised host acceptance not established; multiple overlapping audit stores and wake machinery existed. S7 one authority model, durable handoff; no automatic wake. |
| Browser capture/import/mirroring | Park | Research/archive import only if separately useful. No cookie/session capture, unofficial hosted-history synchronization or attempts to bypass provider restrictions. |
| Provider bridge and capability probes | Re-evaluate | Existing contract/fixtures useful; live eligibility unverified. Use supported authorized interfaces, no inherited credentials. |
| Markers, unattended continuation, automatic worker wake | Retire | Prior approval withdrawn. No translated hidden trigger or workaround. |
| Rust/egui UI, elaborate controller layers, custom widget framework | Retire as implementation | Keep only behavioral requirements; no mandatory Rust port, no duplicate application state systems. |
| Nix/reproducibility, tests, professional docs | Retain | Use Lisp philosophy tooling and independent CI. |

## Data migration boundary

Chatarium remains untouched. Syntrava creates its own XDG state directory and journal; it never writes to the old store. Preserve legacy IDs, exact text, timestamps, attachment metadata and unknown-delivery semantics via an explicit, versioned read-only importer. Prefer raw source archive plus normalized events with origin hashes; no invented remote acceptance or synthetic user authorship. Import is opt-in, preview counts and errors first, deduplicate by source identity, verify replay, and keep rollback/export. No private data in repository.

## Evidence to consult during implementation

[Native campaigns](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/NATIVE_CAMPAIGNS.md), [workstation roadmap](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/AGENTIC_WORKSTATION_ROADMAP.md), [context composer](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/CONTEXT_COMPOSER.md), [coordination](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/COORDINATION_WORKSPACE.md), [memory lifecycle](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/OPENVIKING_MEMORY_LIFECYCLE.md). Inspect exact implementation/fixtures before claiming each contract.
