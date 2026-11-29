# Interface design

Syntrava should look like a deliberate workstation, not a developer diagnostics console. Native GTK4/Libadwaita, with real text selection, standard shortcuts, accessibility and system theme support. Use native widgets and CSS sparingly; no custom rendering engine.

## Layout proposal (schematic; S1.2 preview in progress)

```text
┌ Syntrava ───────────── Project ▾ ─────────────── Overview · Settings ┐
│ PROJECTS / CHATS      │ Conversation title                          │
│ Search…              │ Status · model · last activity               │
│ ▾ Project Alpha      ├───────────────────────────────────┬─────────┤
│   ● Research         │                                   │ Details │
│   ○ Implementation   │      Readable transcript          │ drawer  │
│ ▸ Project Beta       │      selectable text, code blocks │ opt-in  │
│ + New conversation   │                                   │         │
│                      ├───────────────────────────────────┴─────────┤
│ Archive · settings   │ Attach │ Model ▾ │ Composer           Send  │
└──────────────────────┴─────────────────────────────────────────────┘
```

Default workspace: resizable left rail, large central transcript and stable composer; optional context/details drawer collapses without removing draft. Secondary Overview page: project filter, search, concise session rows, observed state, last activity, attention, elapsed when known, open/stop action. Do not put a graph or diagnostics panel in every conversation. Separate settings, memory review, tool approvals and coordination topology views use consistent navigation and context. Keep toolbar actions obvious; keyboard-accessible search and navigation, focus preservation, accessible labels, explicit error recovery.

## Visual grammar

Restrained charcoal/dark default with muted orange accent (proposed, not mandated branding); support system light theme with appropriate contrast. Typography through Pango, normal reading size around 15–16 px, monospace for code, clear headings and timestamps; use consistent 4/8/12/16/24 spacing. Use one accent and neutral surfaces, state colors paired with text/icons, no decorative gradients, dense panels of debug text or competing buttons. Long code blocks scroll horizontally and can be copied; prose wraps, Unicode/bidi/IME and selection work. Avoid overflow at 930 px and normal 1220 px widths; narrow layouts collapse rail/drawer, not composer controls. Use native accessibility tree, focus rings and keyboard navigation.

## Views and interaction

- Project workspace: create/select/rename/archive, folder and template settings, explicit apply; project selection never executes.
- Reader: incremental virtualized history, streaming indicator only when observed, jump to latest and search results without stealing scroll; code copy, link preview and attachments. Imported read-only badges.
- Composer: draft persistence, explicit Send, frozen model/context summary, attachments and capability-aware fallback, stop when active. No programmatic send from background state.
- Overview: running/ready/stopped/failed/uncertain, separate input/QA badges; elapsed only when available; no fabricated token budgets.
- Checkpoint review: objective, facts, pending, provenance anchor; bounded editor and preview; create isolated linked successor; optional reviewed context on next explicit Send.
- Memory: inspect source, verification, admission/revocation and outbox status. Show no raw credentials or private dumps.
- Coordination: compact directed topology and member inbox, edge permissions, message review/status and explicit dispatch; never infer directive as human instruction.
- Settings: grouped General, Appearance, Providers, Memory, Tools, Project. Advanced diagnostics behind inspection. Default settings are safe.

## QA gate

S1 requires actual GTK screenshots normal/narrow, keyboard and input tests (including IME/Unicode), draft persistence and crash-safe local launch. Later phases add screenshot evidence for overview and dialogs, long transcript/large archive profiling, accessibility/contrast checks, error states, light theme and Wayland dogfood. Screenshots contain only disposable fixtures. Batch visual decisions for principal review; do not silently call a mockup accepted.

### Native screenshot evidence

The S1.2 fixture runtime passed normal and narrow X11 and headless Wayland mapping and draft isolation in [CI 46297066531](https://github.com/sguzman/syntrava/actions/runs/46297066531). The screenshot harness launches the installed package on a newly allocated Xvfb display with disposable XDG directories, waits for the real named window, and captures it at normal and narrow widths. The CI artifact is `native-workspace-screenshots`. Geometry and color-count guards are smoke checks only, not proof of design quality, focus, accessibility or absence of clipping. Inspect the actual images before visual acceptance. Host Wayland/IME remains separate.

First visual review: [actual normal/narrow PNGs](https://github.com/sguzman/syntrava/actions/runs/46297897563/artifacts/15324756252) were inspected. Both widths retain readable transcript and composer without obvious clipping in the sample. Static headings were selectable and attracted initial focus; revised preview makes them nonselectable, directs initial focus to composer, flattens inactive conversation buttons, and offers a reversible header control to collapse the rail without losing draft text. These refinements require new screenshots and runtime smoke before acceptance. System dark-theme rendering and host IME remain unverified.
