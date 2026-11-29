# State

## S0 — architecture and environment bootstrap

Principal decision 2026-11-29: independent Common Lisp implementation, preserve working product ideas and test lessons from Chatarium, plan unfinished OpenViking and agent coordination, clean native interface, no application code before bootstrap.

- [x] Establish independent product scope and phase gates.
- [x] Document migration dispositions, architecture, UX, integrations and development policy.
- [x] Author Nix environment, exact reference lock, ASDF metadata and environment-only CI.
- [ ] Verify committed tree and initial environment CI; record exact run and results.
- [ ] Review open design decisions and obtain explicit approval before S1 application code.

Sources: Chatarium main ccc6ea0b6e92a888f12e164e16dbbe2968f98e6f; Common Lisp philosophy main 61b10954f988b567a768e6d6fe2dfdc6be82144b. Source claims are evidence about the old project, not proof of Syntrava parity.

Reference philosophy CI run 46288793423 failed with duplicate dynamic x86_64-linux attribute definition; its GTK smoke and package verification did not run. Syntrava uses a grouped check attribute and the exact same lock, but its own checks are not yet verified. No application source, executable, migration of private data or live integration exists.

Next: check initial CI, repair environment-only failures and finish S0 acceptance review. Do not start S1 before approval.
