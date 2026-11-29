# Integration campaigns

All adapters are capability-scoped, replaceable and disabled or mock-backed until explicitly configured. Offline fixtures exercise the same request/response contracts as actual services. No credentials in git or CI; no alternate route around access controls. A live check is a separate authorized gate.

## Model providers (S3)

Define provider capabilities (model list, streaming text, cancellation observation, attachments, context accounting, tool calls) with evidence and version. A supported authenticated provider/API is chosen and configured by the operator; no assumption that hosted subscription, history or a particular login mechanism includes API access. Freeze request inputs, write durable intent, correlate exact events, show unknown after ambiguous transport and never auto-resend. Use TLS verification, timeouts, bounded parsing, redacted diagnostics. Mock tests for duplicate/reordered/wrong-ID completions, truncated streams, 401/403/429, local cancellation, crash-before/after append, unsupported attachments. Only when eligibility/credentials confirmed: minimal authorized smoke, exact results and limitations. No scraping cookies or reversing private web interfaces.

## OpenViking memory (S5)

[Old lifecycle](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/OPENVIKING_MEMORY_LIFECYCLE.md) documents scoped MCP, bounded summaries, durable private outbox, create-only writes, exact read-back and verified recall; [first live QA](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/OPENVIKING_FIRST_LIVE_QA.md) remains host-specific. Do not claim old server acceptance. Rebuild with one clear memory adapter and explicit scope rather than agents being responsible for remembering to store.

1. Contract discovery against pinned documented service version; configurable endpoint, old localhost 127.0.0.1:1933/mcp is a candidate only. No discovery writes. Mock server handles malformed responses, permissions and outages.
2. User opts in to project/session memory policy. Durable completed turns can enqueue local checkpoint candidates with immutable owner, request/turn ID, source event sequence, digest, bounded reviewed summary. No hidden model summarization request; if external summarization is needed, require explicit authorized Send. No secret/attachment extraction by default.
3. Private durable outbox: pending -> writing -> verified/uncertain/failed. Create-only deterministic artifact identity; exact read-back verifies content/digest and owner. A timeout after possible write is uncertain; reconcile read-only, no blind duplicate or destructive overwrite. Local journal remains authoritative even if service offline.
4. Read scoped by owner and explicit project grant; background retrieval with query revision and revocation epoch; deny cross-project leakage. Memory text is user-level untrusted evidence. Show source and relevance; user reviews admission into next explicit request. Bound budget, document omissions. Revocation invalidates in-flight and cached retrieval.
5. Test restart, duplicate IDs, corrupt content, foreign ownership, stale/revoked grants, server outage, compaction and source trace. Live disposable fixture: discover endpoint, explicit approved write, exact read-back, restart, scoped recall, revoke, prove no leak. Obtain host QA only for actual configured service. No real private transcript required.

Acceptance: verified end-to-end memory lifecycle, not just a callable MCP endpoint. Unverified live service remains visibly pending.

## Tools and execution trust (S6)

Read-only MCP capability discovery; validated exact operation/args and bounded result. Deny by default; explicit approval tied to provider, tool, args, project/workdir, identity and request. Recheck revocation before dispatch; journal proposal/decision/intent/outcome; disclose result admission, not every raw log in context. External isolated runner with constrained file and network rights, resource/time limits, no arbitrary secret inheritance, cleanup. Existing audited sandbox fixtures can be referenced; default old host shell is deliberately not copied. If unrestricted shell is later requested, separate conspicuous explicit authority and threat review; blacklist is not sandbox. No auto-run based on untrusted text. Failure injection: deny, revoke, duplicate/stale route, process crash, oversized output, attempted path escape, ambiguous side effect. Never automatically retry.

## Supervised agent coordination (S7)

[Old coordination workspace](https://github.com/sguzman/chatarium/blob/ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f/docs/COORDINATION_WORKSPACE.md) documents containers, directed edges, typed directive/report/request/result/ack, immutable identities, queue/review/rate-limit and restart behavior; old automatic wake leases and parallel audit surfaces are not carried forward. The principal requested testing this unfinished collaboration workflow.

- One local coordination domain: project container, member/session, role, directed permission edge, message ID, sender and recipient derived from trusted membership, typed kind, immutable content, approval state and provenance. No membership grants authority or provider capacity. Director may issue directive to worker only when edge permits; worker reports/results to director without reverse directive permission.
- Deliveries are local messages, not forged authored turns or execution. Allow, block, queue, approve and bounded rate policy; reject/revoke before admission; FIFO and identity across restart. Explicit review/admit into worker next Send. Separate observed request state from delivery state.
- First synthetic journey: create empty container, director plus two workers, set edges, directive -> queue -> approval -> explicit worker Send on mock -> durable result -> report -> director reviews. Test reverse directive, foreign member, spoofed sender, duplicate, revoked queued permission, interrupted worker, archive/restart, no auto dispatch on delivery or timer. Inspect topology and audit UI.
- Only after synthetic parity and separate eligibility check, a human-supervised authorized live run may verify end-to-end model/tool exchange. No unattended worker wake, hidden continuation triggers or attempts to exceed service limits. Stop when authority is missing, request unknown, or approved tasks complete.

Acceptance: real integrated synthetic test with durable ownership, permission, UI and recovery evidence; live acceptance recorded separately.
