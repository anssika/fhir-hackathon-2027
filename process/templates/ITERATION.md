# Iteration NNN — <name>

> Level 1 document. One round of work. Filled in from
> `process/templates/ITERATION.md`. See `process/PROCESS.md`.
>
> Status: `spec` | `design` | `tests` | `implement` | `verify` | `done`
>
> **Keep this short.** This doc holds only what the source *can't* tell you:
> intent, the acceptance contract, decisions/assumptions to review, and real
> verify results. The *how* — approach, class design, pinned APIs, deviations —
> lives in the code, the tests, git history, and memory. Don't restate it here.

## Goal

<What this round delivers, and why. 2–3 sentences.>

## Acceptance criteria

<Concrete, testable statements — the contract. Each maps to at least one test.
Phrase them so pass/fail is unambiguous. Name the test methods after these where
it helps the reader cross from doc to code.>

- [ ] <criterion>
- [ ] <criterion>

## Decisions & assumptions to review

<Ephemeral — the few things you need the reviewer to catch at the gate before code
exists. Decisions with their one-line why; assumptions Claude had to make.
Reusable reference detail (e.g. a pinned vendor-API chain) goes to memory, not
here. Design/test-plan thinking happens in conversation at the gate; only what the
reviewer must sign off on gets written down.>

- <decision — why>
- <assumption>

## Verify

<REAL results — the non-negotiable gate. One line: compile + test pass/fail counts,
dated. Then any lesson worth propagating, and where it went (charter, CLAUDE.md,
a guardrail skill, or memory).>

- <e.g. `6/6 green (2026-12-23), FHIRSERVER ns. Compile clean.`>
- Lesson: <...> → <where it was folded back, or "none">
