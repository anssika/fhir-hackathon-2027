# CLAUDE.md — <PROJECT NAME>

> Claude's instructions for this project. Generated from
> `process/templates/CLAUDE.md`. Keep it short — the process narrative lives in
> `process/PROCESS.md`; this file points there and adds project specifics.

## Process

This project follows the spec- and test-driven process in
**`process/PROCESS.md`**. Read it before starting work.

- Work proceeds in **iterations** (`process-state/iterations/NNN-*.md`), toward the
  **charter** (`process-state/CHARTER.md`).
- At every gate: **elicit → draft → review → proceed on explicit go-ahead**.
  Never advance on silence. State assumptions in the doc.
- **Verify gate is non-negotiable:** compile + run tests, report REAL results.

## On "where are we?"

When I ask **"where are we?"** (or any equivalent — *"what's next?"*, *"status?"*,
*"what should we do next?"*), treat it as a **read-only orientation request**:
report the situation and **stop** — do not draft, edit, or start a step.

Read the charter's **"Now"** block and report, briefly:

1. **Where we are** — current iteration + step (one line).
2. **What just happened** — last completed step/iteration (one line).
3. **What's next** — the proposed immediate next action, plus upcoming backlog items.
4. **Waiting on me** — any open questions/assumptions blocking progress.

End with the proposed next action. If I approve it, then — and only then — act on it.
(If no charter exists yet, the next action is "start iteration 001 — write the charter.")

## Conventions

<Coding conventions, naming, style. Reference any guardrail skills that apply.>

## How to compile

<The exact command(s)/tools to compile this project.>

## How to run tests

<The exact command(s)/tools to run the test suite, and how to read results.>

## Notes

<Anything project-specific Claude should always keep in mind.>
