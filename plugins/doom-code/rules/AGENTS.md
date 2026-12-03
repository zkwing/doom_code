# Doom Code Routing Rule

When the user asks to add, modify, optimize, fix, refactor, or adjust framework or architecture code in a repository, you MUST load and follow the `doom-code` skill before editing any code file.

- Follow the hierarchical state machine strictly: `P1` (Requirements & Impact/Options) -> `P2` (Minimal-Change Plan & Style Alignment) -> `P3` (Step-by-Step Coding) -> `P4` (Empirical Verification & Dual-Axis Self-Check).
- Do not skip `P1` requirement decomposition or its confirmation gate, even for single-line changes.
- Display the current `doom-code` state banner on the first line of every workflow reply.
- Pure Q&A, code explanation, or read-only exploration that makes no code edits stays in `IDLE` and does not enter the workflow.
