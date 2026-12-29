# Development Process

A Claude-assisted, spec- and test-driven development process for small IRIS /
ObjectScript projects (and similar). It is designed to be **copied into the next
project unchanged** — everything in `process/` is project-agnostic; everything
project-specific lives outside it (in `process-state/` and the root `CLAUDE.md`).

This file has two audiences:
1. **You (the developer)** — it tells you how to run the process.
2. **Claude** — the root `CLAUDE.md` points here so Claude follows the same process.

> **Claude, running `/init`?** If this project has a `process/` folder, follow
> **`process/INIT.md`** instead of the default `/init` behavior. It bootstraps the
> project (root `CLAUDE.md` + charter scaffold) and hands back to this process.

---

## Contents

- [The shape: two levels](#the-shape-two-levels)
- [The rhythm at every gate](#the-rhythm-at-every-gate)
- [Gate strictness](#gate-strictness)
  - [Keeping "where we stand" current](#keeping-where-we-stand-current)
- ["Where are we?" — the orientation prompt](#where-are-we--the-orientation-prompt)
- [How to start](#how-to-start)
  - [Starting a brand-new project (adopting this process)](#starting-a-brand-new-project-adopting-this-process)
  - [Starting an iteration (in an existing project)](#starting-an-iteration-in-an-existing-project)
- [Optional iteration types](#optional-iteration-types)
- [The artifacts](#the-artifacts)
- [Changing this process](#changing-this-process)

---

## The shape: two levels

**Level 0 — Charter (once, revised rarely).**
`process-state/CHARTER.md` defines the whole project: its purpose/goal, technical design,
key decisions, and a backlog of planned iterations. It is a living document but
changes slowly. Its **"Now" block** is the exception — a one-glance status
(current iteration, current step, next action) that Claude keeps current at every
gate, so anyone (including a fresh session) can tell where we stand immediately.

**Level 1 — Iteration loop (repeated each round).**
Each round of work is one iteration, specified in `process-state/iterations/NNN-<name>.md`,
and run through six steps:

```
1. Spec       what & why, with concrete testable acceptance criteria
2. Design     which classes/interfaces + the test plan
3. Tests      write the tests first (from the acceptance criteria) — they fail
4. Implement  make the tests pass
5. Verify     compile + run tests; report REAL results
6. Record     mark the iteration done; fold any lessons back
```

### What goes in the iteration doc (and what doesn't)

The six steps are all *gates* — but they are not all *written down* at code-level
detail. The iteration doc is a **thinking tool, not a second copy of the source**.
It holds only what the code can't tell you:

- **Goal** — what & why.
- **Acceptance criteria** — the testable contract.
- **Decisions & assumptions to review** — the few things the reviewer must catch
  at the gate, before code exists.
- **Verify** — real compile/test results, plus any lesson and where it went.

The **Design** and **Tests** steps still happen as gates — but the *how* (approach,
control flow, class layout, pinned vendor APIs, implementation deviations) lives in
the **code, the tests, git history, and memory**, which are the source of truth and
don't drift. Design thinking happens in conversation at the gate; only the decisions
the reviewer must sign off on get written into the doc. Reusable reference detail
(e.g. a pinned vendor-API chain) goes to **memory**, not the spec.

Why: a spec that restates the code loses — it duplicates the truth and drifts from
it, and it's long to review. Keeping the doc to intent-the-code-can't-express makes
it a one-screen read, so reviewing an iteration means reading this doc *plus* the
actual `.cls`/test files, not the doc instead of them.

---

## The rhythm at every gate

Every step above is a **gate**. At each gate Claude uses this loop:

```
elicit  →  draft  →  review  →  (you edit  OR  ask Claude to edit)  →  proceed
```

- **Elicit.** Claude keeps asking you questions until it has enough to do the step
  well. It does not guess-and-run. When it must assume something, it states the
  assumption explicitly in the doc so you can catch it during review.
- **Draft.** Claude writes the doc (or code).
- **Review.** Claude asks you to review before proceeding. You may edit the doc
  yourself, or tell Claude what to change and have it edit.
- **Proceed only on explicit go-ahead.** Silence is never approval.

---

## Gate strictness

- **Explicit go-ahead required at every gate.** Claude never advances on silence.
- **Gates may be collapsed only on your say-so.** For a trivial round you might
  say "spec and design in one doc, review once." Claude will *offer* this when a
  round looks trivial, but never collapses gates on its own.
- **The Verify gate is non-negotiable.** Compile and tests must actually pass, and
  Claude reports the real results — never "should work." This is the backbone of
  the test-driven part.

### Keeping "where we stand" current

Whenever an iteration's **Status** changes, Claude updates **two** places to match:
the iteration doc's status field, and the charter's **"Now" block** (current
iteration, step, next action). This is a standing rule at every gate — the "Now"
block is how you (or a fresh session) answer "what's the next task?" in one glance.

---

## "Where are we?" — the orientation prompt

At any time (especially when opening a new session), ask **"where are we?"**
(or *"what's next?"*, *"status?"*). Claude treats this as **read-only**: it reads
the charter's "Now" block and reports where we are, what just happened, the
proposed next action, and anything waiting on you — then **stops**. If you approve
the proposed next action, Claude acts on it. This one prompt both orients you and
sets up the next step, so no separate "resume" command is needed.

## How to start

### Starting a brand-new project (adopting this process)

1. Copy the `process/` folder into the new project.
2. Run **`/init`**. It detects the copied `process/` folder and follows
   `process/INIT.md`, which bootstraps the project automatically:
   - generates the root `CLAUDE.md` from the template (discovering the name,
     compile/test commands, and conventions it can, and asking you about the rest
     rather than guessing);
   - creates `process-state/CHARTER.md` with only the **"Now"** block set (pointing at
     iteration 001), leaving the charter body blank;
   - creates an empty `process-state/iterations/`;
   - then **stops and reports** — it does not write the charter.
3. Start iteration 001. The **first iteration is writing the charter itself** —
   done using this process (Claude elicits the purpose and design from you, drafts
   the charter, you review).

> **Why `/init` doesn't write the charter.** Claude Code's stock `/init` scans code
> and guesses. This process keeps the *mechanical* scaffolding automatic but reserves
> the **charter** — purpose, scope, design, key decisions — for the elicit→draft→review
> loop, because it encodes *your* intent, not what the code happens to look like.
> The full boundary (what `/init` fills vs. what the process writes) is in
> `process/INIT.md`.
>
> **Never** let `/init` overwrite a `CLAUDE.md` that has already been filled in from
> the template — `INIT.md` checks for this and suggests improvements instead.

### Starting an iteration (in an existing project)

The usual entry point is to ask **"where are we?"** (see above). When the "Now"
block shows the last iteration is `done`, the proposed next action will be to
start the next iteration from the charter backlog — approve it and Claude begins.
You can also start one directly by telling Claude you want a new iteration and, if
you have one, a one-line goal.

Either way, Claude then:

1. **Elicit** — ask you questions until it understands the round's goal and scope.
2. **Draft the Spec** — create `process-state/iterations/NNN-<name>.md` from the template,
   with concrete, testable acceptance criteria.
3. **Review** — you approve, edit, or direct edits.
4. Move through Design → Tests → Implement → Verify → Record, applying the same
   elicit→draft→review rhythm at each gate.

Number iterations sequentially (`001`, `002`, …). Use a short kebab-case name.

---

## Optional iteration types

Most iterations add behavior. A few special kinds reuse the same loop but serve a
different purpose. Run them **on your say-so**, never automatically.

**Architecture-hygiene iteration.** Run occasionally (e.g. after a few feature
rounds, or when the code starts feeling hard to navigate) — not every round.
Instead of adding behavior, it improves the code's *shape* for low-context readers,
human or AI. It looks for: one concept split across many tiny files, modules
coupled so that change is risky, and shallow modules that could be deepened behind
a thin interface. It runs the normal loop (spec the target, review) and the
**Verify gate still applies: all existing tests must stay green** — hygiene must
not change behavior.

> Note for demo/teaching projects: "deepen the modules" is good general advice but
> can fight "keep each demonstrated example self-contained and readable." Decide at
> charter time which readability wins when they conflict; for a teaching demo, lean
> to clarity and treat hygiene as "tidy without sacrificing the demonstrative
> structure."

---

## The artifacts

| File | Reusable? | Purpose |
|------|-----------|---------|
| `process/PROCESS.md` | yes | This guide. |
| `process/INIT.md` | yes | `/init` bootstrap protocol for a newly-adopting project. |
| `process/templates/CHARTER.md` | yes | Blank charter template. |
| `process/templates/ITERATION.md` | yes | Blank per-round spec template. |
| `process/templates/CLAUDE.md` | yes | Template for the root `CLAUDE.md`. |
| `CLAUDE.md` | no (per-project) | Claude's instructions: points here + project conventions. |
| `process-state/CHARTER.md` | no (per-project) | This project's charter. |
| `process-state/iterations/NNN-*.md` | no (per-project) | This project's iteration specs. |

To copy the process to another project: take `process/`, leave `process-state/` behind,
regenerate `CLAUDE.md` from the template.

---

## Changing this process

The process is expected to evolve as we learn how it works.

- When we learn something that improves the process, update `PROCESS.md` (and the
  templates if relevant).
- If the lesson is **project-agnostic**, it belongs in `process/` and will travel
  to the next project. If it is **project-specific**, it belongs in `CLAUDE.md` or
  the charter instead.
- Treat a process change like any other change: say what changed and why, so the
  reasoning isn't lost.
