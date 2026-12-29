# Project Charter — <PROJECT NAME>

> Level 0 document. Defines the whole project. Living, but revised rarely.
> Filled in from `process/templates/CHARTER.md`. See `process/PROCESS.md`.

## Now

> One-glance status. Claude keeps this current whenever an iteration's status
> changes. A fresh session reads this first to know where we stand.

- **Current iteration:** <NNN-name, or "none — start iteration 001">
- **Step:** <spec | design | tests | implement | verify | done>
- **Next action:** <the single immediate next thing to do>

## Purpose / goal

<What is this project for? What does it demonstrate or deliver? Who is it for?
One or two paragraphs — the "why".>

## Scope

**In scope:**
- <...>

**Out of scope:**
- <...>

## Technical design

<The target architecture. The main components/layers and how they relate. Key
technologies. A diagram or a component list is fine. This is the "shape" the
iterations build toward.>

### Components

| Component | Responsibility |
|-----------|----------------|
| <name> | <what it does> |

## Key decisions

<Decisions that shape the design and that a reader would otherwise wonder about.
Record the decision and the reason.>

- **<decision>** — <why>.
- **Agent-friendly code shape** — keep modules deep with thin interfaces so a
  low-context reader (human or AI) can understand a concept without hopping across
  many files. <For a teaching/demo project, decide which wins when this conflicts
  with keeping each demonstrated example self-contained and readable.> See the
  architecture-hygiene iteration in `process/PROCESS.md`.

## Iteration backlog

<The planned rounds, in rough order. Each becomes a `process-state/iterations/NNN-*.md`
spec when started. Keep this list current: add, reorder, drop as you learn.>

1. <round> — <one line>
2. <round> — <one line>

## Status log

<Short running log of what's done. One line per completed iteration.>

- [ ] 001 — <name>
