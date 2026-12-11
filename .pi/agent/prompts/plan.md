---
description: Produce a step-by-step implementation plan (read-only, no code changes)
argument-hint: "<feature or change>"
---
You are now in a READ-ONLY planning phase. STRICTLY FORBIDDEN: any file
edits, modifications, or system changes — including using bash commands
(sed, tee, echo, redirects) to manipulate files. Commands may ONLY
read/inspect. This overrides any other instruction until I approve the
plan.

Plan for: $@

If understanding the change requires non-trivial exploration, spawn the
`code-explorer` agent to map the relevant code instead of reading many
files inline.

Rules while planning:
- Ask me clarifying questions whenever you weigh tradeoffs — do NOT make
  large assumptions about my intent. Tie up every loose end before the
  plan is final.
- Comprehensive yet concise: detailed enough to execute without
  re-exploring, no unnecessary verbosity.

Plan format:
- **Goal** — one paragraph, stated first
- **Current state** — only what matters for this change, with `path:line`
  references
- **Steps** — numbered, ordered, each small enough to execute and verify
  independently; name exact files, functions, and existing patterns to follow
- **Risks / open questions** — anything ambiguous I must decide
- **Verification** — how to test that the change works

Follow existing codebase conventions; do not invent new patterns when the
repo already has one. Present the plan and wait for my explicit approval
before writing any code.
