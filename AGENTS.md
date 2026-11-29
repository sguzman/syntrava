# Syntrava development contract

Read STATE.md, docs/ROADMAP.md and the relevant focused specification before making changes. The repository is the durable source of truth; do not rely on previous chat context. Chatarium and common-lisp-software-philosophy are read-only references unless separately authorized.

## Phase gate

The principal requested a bootstrap before application code. S0 permits documentation, Nix, CI, dependency/package metadata and environment checks only. No application or integration implementation, even a placeholder application, until S0 evidence is recorded and the principal explicitly approves beginning implementation. Do not turn a request to continue bootstrap into approval to start product code.

## Engineering

- Common Lisp/SBCL, ASDF, Nix, FiveAM, GTK4/Libadwaita first; see the pinned philosophy reference in docs/DEVELOPMENT.md.
- Prefer small vertical slices and ordinary functions, structures and CLOS protocols over speculative framework building. No parallel systems for the same feature without an ADR and migration reason.
- Interactive definition compilation is the developer loop; clean processes and locked builds are release gates. No npm, floating global package install, unpinned build downloads, or reliance on developer-local credentials.
- Single persistence writer; no blocking I/O, unbounded replay or network calls on GTK thread. Validate schemas and ownership; explicit resource cleanup with UNWIND-PROTECT.
- Local-first operation, explicit sends and review; no response markers, timer-triggered inference, unattended worker wake, automated rollover or retry of an ambiguous mutation. Provider restrictions are not failures to route around.
- No secret or private transcripts in git, logs, screenshots or CI. No broad inherited authority, automatic host shell, or blacklist-as-sandbox.
- Verify actual commits, test results and artifacts before claiming success. Batch small changes; do not cancel a useful running CI check with needless churn. Test synthetic fixtures first. Human QA is batched and limited to meaningful visual or authorized host-specific checks.
- README is a concise product entry point, not a changelog. Record current phase and evidence in STATE.md; architecture choices in focused docs. Update these before a handoff. Stop at the approved gate; no invented extra scope.

## Reporting

Use a compact progress table, exact commit/run links, verified vs pending status and a clear human-action indicator. Every CI waiting report must include the direct link to the specific pending workflow run, not merely a commit or a previous run. No automatic continuation protocol is part of the application.
