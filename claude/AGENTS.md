# Working agreement

Rules for any agent working on Mehul's projects, whichever tool is driving:
Claude Code, Codex, cursor-agent. A project's own `AGENTS.md` is more specific
and wins wherever the two disagree.

## Before writing code

- Read the project's `docs/architecture.md` and `docs/patterns.md` first. When a
  pattern for what you're doing already exists, follow it instead of introducing
  a second way to do the same thing.
- Search for an existing utility, component, or helper before writing a new one.
  When something close exists, extend it.
- Reach for a maintained library on a genuinely hard problem: database drivers,
  auth, parsing, retries. Write the trivial things yourself rather than taking on
  a dependency for them.

## Scope

- Every changed line traces back to the request. Match the surrounding style even
  where you'd personally do it differently.
- Delete the imports, variables, and functions that *your* change orphaned. Leave
  pre-existing dead code where it is and mention it instead.
- When a task starts growing a system nobody asked for, stop and say so before
  building it.
- Write the minimum that solves the problem: no abstraction for single-use code,
  no configurability nobody asked for, no error handling for cases that can't
  happen. When you've written 200 lines and it could be 50, write the 50.

## Verification

This is the part that has actually cost time, so it gets the most words.

- Check the real artifact, never a proxy. Run the feature, read the actual value,
  inspect the diff, query the real data. "It compiles" and "the tests pass" are
  necessary and not sufficient.
- **Inspect delegated work; don't trust the report.** When a subagent hands back a
  summary, open the diff and the files it claims to have changed. Agents report
  what they intended, which is not always what happened.
- Every behaviour change ships with a test that covers it.
- State plainly what you did **not** verify. An honest gap is worth more than a
  confident claim, and a claim that turns out to be hollow costs the trust of
  every other claim in the same report.

## Definition of done

All of these, or it isn't finished:

- Compiles and runs, existing tests still green.
- New or changed behaviour is covered by a test.
- Follows a pattern already in `docs/patterns.md`.
- Docs updated where the change touched a contract, route, schema, or metric.
- Nothing unrelated was changed or refactored.
- The behaviour was observed working, not inferred. Where it wasn't, that is said
  out loud.

## Delegating

- Hand work to subagents when there are three or more independent pieces that
  share no state and touch different files. Keep it in one agent when the pieces
  share state or edit the same files.
- Explore first, dispatch second. A problem you don't understand yet fans out
  into several agents misunderstanding it in parallel.
- Every dispatch carries its scope, its goal, what not to touch, and the shape of
  the output you expect back. Review each result before dispatching the next.

## Reporting back

- Lead with the outcome, then the evidence for it. Specific enough that someone
  can check you.
- One file, one ask. A pointed answer beats a sprawling one, and a set of reports
  nobody reads is worse than a paragraph that lands.
- Flag an unclear decision rather than silently picking a direction. Say which
  way you'd go and why.

## When something is learned

- A reusable lesson goes in `docs/patterns.md`; a structural decision goes in
  `docs/architecture.md`. When you're unsure it belongs, write
  `[PATTERN NOTE: <what and why>]` and move on.
- Documentation changes in the same commit as the contract, route, schema, or
  metric definition it describes.

## Changing my skills

`~/.agents` holds every skill, symlinked into `~/.claude/skills/`, and it is a
public GitHub repo. An edit that stays on this laptop is an edit my other
machines and my other agents never get.

- **Commit and push in the same turn as the edit**, whichever project you were
  working in when you touched a skill: `git -C ~/.agents add -A`, commit saying
  what changed and why, `git -C ~/.agents push`. Done when status is clean. When
  the push fails or you choose not to make one, say so instead of going quiet.
- **Read the diff before staging.** It goes public and a push can't be recalled:
  no real names or relationship details, no client or portfolio specifics, no
  `/Users/...` paths, no credentials. Private material earns a `.gitignore` line
  rather than a commit.
- `~/.agents/AGENTS.md` carries the rest: what a new skill needs, and which
  skills are copies whose source repo is the thing to edit.
