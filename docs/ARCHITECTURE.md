# Architecture

A local-first modular desktop, not a distributed agent platform. One process and one authoritative writer until a measured need justifies another process. Keep the dependency graph shallow. Common Lisp is the application language; external services and established native libraries are adapters, not duplicated infrastructure.

```mermaid
flowchart TD
    UI[GTK4 / Libadwaita] --> APP[Application commands and read models]
    APP --> CORE[Pure domain transitions]
    APP --> STORE[Single durable writer]
    STORE --> JOURNAL[(Versioned JSONL journal)]
    JOURNAL --> INDEX[Rebuildable SQLite projections]
    INDEX --> APP
    APP --> PORT[Explicit adapter protocols]
    PORT --> PROVIDER[Authorized model provider]
    PORT --> MEMORY[OpenViking]
    PORT --> TOOLS[Isolated MCP runner]
```

## ASDF/package boundaries (planned, not implemented)

| System | Responsibilities | Forbidden dependencies |
|---|---|---|
| syntrava/core | IDs, domain structures, validated commands/events, pure reducers, conditions, lifecycle invariants | GTK, database, network |
| syntrava/store | Journal codec, append/recovery, migrations, single writer, rebuildable index | GTK, transport |
| syntrava/app | Request snapshots, project/session use cases, context plan, orchestration policy, read models | GTK-specific widgets |
| syntrava/adapters | Versioned provider, OpenViking, tools, sandbox and OS adapters | GUI |
| syntrava/desktop | GTK view models, rendering, input, accessibility, main-thread dispatch | Direct journal writes, direct network |
| syntrava/tests | FiveAM, synthetic adapters, golden fixtures, crash injection, GUI smoke | Real credentials |

Start as few systems as needed for each slice; split only at these real boundaries. The bootstrap ASDF descriptor contains metadata only.

## Canonical concepts

Project (ID, name, optional folder, reusable settings); conversation/session (ID, project, title, predecessor, lifecycle); message (ID, owner, role, exact content, attachment refs, source); turn (authored message, scope); request (unique ID, turn, frozen settings/context/attachment refs, dispatch sequence); event (sequence, schema/version, UTC time, typed scope, payload); checkpoint (reviewed objective/facts/pending, exact journal anchor, predecessor); tool proposal/decision/outcome (distinct IDs, scoped capability); memory artifact and admission (owner, provenance, verification state, explicit grant); coordination container, member, directed edge, message and decision (immutable IDs). A project grouping grants no execution or cross-session context authority.

## Persistence and concurrency

Authoritative versioned UTF-8 JSONL event log, private XDG_STATE_HOME/syntrava directory, monotonically increasing sequence and stable opaque IDs; SQLite search/read models are rebuildable, not authority. Store large attachments as content-addressed files with explicit digest and size; synchronize file before committing reference. One writer queue acknowledges only durable operations; write/fsync error leaves operation unconfirmed and visible. Preserve originals for migration; detect truncated tail and corrupt interior explicitly. No silent repair of ambiguous data. Atomic settings replacement with private permissions; checkpoint and coordination mutations use the journal rather than independent competing authoritative files. Secrets in OS keyring or explicitly supplied secure configuration, not journal; no logs containing secrets. Exports exclude credentials and warn before exporting private content.

UI main thread consumes bounded, immutable view snapshots; writer, read/search and transport workers publish correlated results via queues. Coalesce streaming render events without losing final text. Never run expensive projection or I/O in a paint callback. Stale query/index revisions and wrong owners are rejected. Limit queue growth and cancel local work cleanly. Start with one serialized external request, distinct logical sessions; no promise of parallel provider calls.

## Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Draft
    Draft --> Saved: explicit Send / durable authored event
    Saved --> DispatchRecorded: durable request intent
    DispatchRecorded --> InFlight: correlated observed acceptance/output
    DispatchRecorded --> Unknown: interrupted or ambiguous
    InFlight --> Completed: durable matching terminal event
    InFlight --> Failed: observed matching failure
    InFlight --> Unknown: interrupted
    InFlight --> Stopped: confirmed local cancellation
```

Local completion observation and durable completion are distinct; show saving/uncertain when terminal append not acknowledged. Stopped locally does not prove remote cancellation. Only exact request ID, turn and ownership may advance state. No retries of ambiguous requests. On restart replay state and mark unresolved dispatches uncertain; never resend automatically. Human input/QA annotations are independent of delivery. A successor is local preparation, not a dispatched request. Rate/auth/security failure is not a context rollover reason.

## Context composition

At explicit Send capture model, instructions, behavior options, transcript cutoff, reviewed memory/attachments/tool evidence and exact ownership. Freeze settings until dispatch; validate the authored acknowledgment and request intent before adapter call. Bound UTF-8 size with explicit inventory and omission reason; tokenizer counts only if verified for actual provider/model. Preserve current authored text and reviewed essential context or fail closed; no silent truncation. Never elevate imported/peer/tool/memory text to system or developer authority. Store metadata and provenance, not duplicated secrets.

## Decisions and open questions

D01 Linux-first GTK4/Libadwaita; validate cl-gtk4 and native bindings in S1. D02 JSONL authority, SQLite derived indexes; validate library and crash durability S2. D03 single writer and explicit commands; no general event framework. D04 authorized adapter interface; provider selection and access remain separate decisions. D05 prefer native UI, not browser shell. D06 no automatic inference continuation. These are the bootstrap defaults, not measured performance or proven integration compatibility. The remaining decisions are deliberately assigned to their first relevant phase:

| Decision | Gate | Default / required evidence |
|---|---|---|
| GTK binding and native executable packaging | S1.1 | Prefer pinned cl-gtk4; verify binding closure and actual native launch; narrow CFFI fallback if needed. |
| Small local workspace persistence | S1.3 | Versioned private local state behind a writer contract; explicit restart and failure tests. |
| JSON codec, journal durability, SQLite adapter, import format | S2 | Golden UTF-8/JSON fixtures, crash tests, read-only import preview; index rebuild parity. |
| Provider and HTTP/SSE libraries | S3 | Supported authorized adapter selected with operator; synthetic correlation and fault fixtures before live access. |
| Attachment lifecycle and retention | S4 | Content-addressed private files, explicit size and retention choices, verified references and export. |
| OpenViking service version and scope | S5 | Documented capabilities, disposable service and scoped read-back tests. |
| Tool sandbox and coordination policies | S6/S7 | Explicit authority, denial/revocation/crash and integrated synthetic journey. |
| Performance budgets | S1 baseline; refine S2/S8 | Measure real workload before imposing thresholds. |

Record each selected implementation dependency and trade-off in a short ADR at its gate. Do not accumulate speculative libraries or frameworks in S0. No outstanding design choice blocks finishing bootstrap; none of these future choices is represented as verified.

### S1.3 decision: temporary workspace metadata store

Use pinned Nixpkgs `sbclPackages.sqlite` (ASDF sqlite) and SQLite itself for the small S1 workspace state. The public store API owns project/session mutations, owner checks, selection and exact text; SQL parameters are bound, schema version is explicit, foreign keys are enabled and synchronous=FULL. IDs remain stable across rename and restart. Embedded NUL is rejected explicitly because text binding semantics may truncate it. Unknown schema fails closed. This database is the sole S1 metadata authority, not a second history database. No transcripts or request events are stored here. S2 must migrate and verify the project/session/draft/selection values before retiring the S1 database, with the original retained for recovery. The desktop must use a serialized writer and private XDG directory; neither is connected in this commit. FiveAM exercises the isolated API before GUI integration. No claim of crash-injection or host permission verification yet.

The S1 workspace-worker system owns SQLite on one SBCL thread. UI will submit an explicit typed command and poll correlated results; no arbitrary closures enter the writer queue, no database I/O in GTK callbacks, outstanding commands and acknowledgments are bounded, and native errors are unconfirmed rather than silently retried. Startup opens the store on the worker and publishes result 0; shutdown stops admission, drains and joins outside the event loop. The app-specific XDG directory must be owned by the current user, mode private, and not a symlink; existing database must be private regular single-link file. New DB is chmod 0600 before ready acknowledgment. Parent XDG location is trusted as user configuration; no protection against a hostile same-UID process is claimed. This is one writer per instance; desktop single-instance enforcement and failure presentation remain integration gates. Worker tests are independent of GTK.

## S1 desktop integration

The desktop is a command client of `syntrava/workspace-worker`; it never opens SQLite. It submits a fixed command vocabulary, tracks operation IDs and consumes result snapshots on a GTK timeout. Initial empty state creates a local project/session; subsequent launch restores selected identities and exact draft. Draft changes schedule a short generation-guarded debounce. Results explicitly distinguish saved, rejected, busy and unconfirmed. No model send is wired to the composer. On process exit, the application joins the worker after the GTK event loop; accepted commands drain before SQLite closes. Current implementation smoke exercises initial creation, selected session restore and a Unicode draft write; restart verification is in the worker tests and will be extended to the packaged desktop journey. The present rail shows current project/session and create controls; full multi-item browsing/rename UI remains in S1.3.
