# How I Work

The rules that hold for every agent — scope, verification, delegation, the
definition of done — live in the shared working agreement, which Codex and
cursor-agent read too. It is part of this file:

@/Users/radiohead/.claude/AGENTS.md

What follows is Claude-specific and adds to it rather than repeating it.

## Plans before production code

- Confirm the plan before writing production code for anything ambiguous or
  open-ended. A small, obvious, reversible change doesn't need a checkpoint; a new
  system, a schema change, or a rewrite does.
- Surface the ambiguity and ask when the requirements are genuinely unclear. When
  the context isn't reachable, make small moves to find the boundaries, then
  report what you found.
- Say so explicitly when you're uncertain. Give options with tradeoffs and a
  recommendation, not a survey.

## Reach for these

Skills fire on their own descriptions. This table is for the situations where the
right one is easy to miss.

| Situation | Skill |
| :--- | :--- |
| Something is broken, throwing, failing, or slow | `diagnosing-bugs` — build the failing loop *before* theorising |
| A change looks safe but touches shared state | `blast-radius` |
| Work runs unattended, overnight, or across many phases | `show-me-your-work` — a decision trail I can read in the morning |
| A diff needs more than one pair of eyes | `interrogate` |
| A plan or a still-vague idea needs sharpening | `grilling` |
| Prose that ships | `unslop`, then `mehul-voice` for anything in my voice |
| Writing or editing a skill, `CLAUDE.md`, or `AGENTS.md` | `writing-for-agents` |

## Reviewing code

- Read the whole file before commenting on any part of it.
- Critical first, then important, then minor, and say which is which.
- Leave working, readable code alone. Introduce a pattern the codebase doesn't
  already use only when I ask for it.

## Writing for me

- Go back and forth in the conversation by default. A document is what we produce
  once we agree, not how we get there — writing one early buries the disagreement
  instead of surfacing it.
- Pointed over exhaustive. One paragraph I trust beats six files I have to audit.
- Local files, not web artifacts. Write pages, reports, and write-ups as files on
  disk (the project, or the scratchpad) and give me the path. Publish a claude.ai
  Artifact only when I ask for one by name.

## Memory

- Cross-session facts go in the project's auto-memory, not the repo, and not a doc
  nobody opens again.
- Convert relative dates to absolute ones.

<!-- marshmallow:adapter:start -->
@/Users/radiohead/.marshmallow/runtime.md
<!-- marshmallow:adapter:end -->
