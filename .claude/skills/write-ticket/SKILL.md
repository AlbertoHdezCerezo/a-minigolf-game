---
name: write-ticket
description: Write or update an A Minigolf Game GitHub issue (ticket) with the References/What/Why/How template, traced to the GDD sections it covers. Use whenever a ticket is proposed, created, refined or moved to Ready.
---

# Write ticket

Tickets are written together with Alberto: propose the text first, one ticket at a time, and create the issue after he confirms (unless he says to go ahead on his own). Keep explanations brief; snippets carry the detail.

## Template

Every issue uses `.github/ISSUE_TEMPLATE/ticket.md`:

```markdown
## References
- **Milestone:** [<milestone name>](https://github.com/AlbertoHdezCerezo/a-minigolf-game/milestone/<number>)
- **GDD:** [Core gameplay › Aiming](<link to the GDD section>), … (or "none")
- **Design:** [Aim ring mock-up](<link>), … (or "none")
- **Depends on:** #10, … (or "none")
- **Related:** #12, … (or "none")

## What
**Done when:** …
**Tests:** …
## Why
## How
```

### References
The References are how whoever picks the ticket up finds its context: they read the ticket and the sections it links, nothing else. So link precisely.

- **GDD** links the exact sections of the game design document the ticket covers: the heading anchor, not just the document. When the GDD gives an item an ID (an experiment such as `E01`, a reference such as `R01`), name it in the link text: `[E01 Aim and power feel](<link>)`. List every section the ticket covers, or write "none" (e.g. tooling).
- **Design** links the mock-ups, tablet sketches and design canvases the work follows. Link the page or frame, not just the canvas.
- Issues are read on GitHub, so links are absolute: `https://github.com/AlbertoHdezCerezo/a-minigolf-game/blob/main/docs/...`.
- The milestone is always a link, not just a name. Related issues and PRs as `#N`.
- **Depends on** lists the tickets that must be merged before this one can start. The milestone session reads it to decide what runs in parallel (`run-milestone`), so keep it exact.
- The GDD is Alberto's document. If a section is missing, wrong or contradicts what the ticket needs, raise it with him; the fix goes into the GDD first, not into the ticket.

### What
What the ticket is about and what we will do, in plain words. One short paragraph, then:

- **Done when:** a checklist of what is achieved at the end, at the highest level: what the player or Alberto can do, which requirement holds, each with its requirement IDs (none for tooling with no requirement). Outcomes, not artifacts: no class names, methods, files or settings; those belong in the How. Together the tickets of a milestone cover every requirement in its GDD scope.
- **Tests:** the tests by level (unit, simulation, scene), in one line.
- When the result is a matter of taste (particles, colours, a look), say so: the session explores options with Alberto and iterates until he picks one.

### Why
Why we need it: the GDD section or pillar it serves, the risk it answers, what it unblocks, which milestone goal it serves.

### How
- Written by the ticket session as its plan (`work-ticket`), and agreed with Alberto before the ticket moves to **Ready**. It may be empty in Backlog, or hold a sketch agreed earlier (the architecture review), marked as a starting point.
- Written for someone with very little context. Use as many paragraphs and code snippets as needed: which scenes, nodes, scripts and resources change, how they work together, what the player sees and feels.
- Plain, human-friendly language first; code snippets complement it (public methods and signals, usage examples, Resource shapes, the states of a state machine). Keep snippets short and runnable-looking, in typed GDScript for Godot 4.
- Follow the GDD and say which sections the How relies on (they also go under References › GDD).

## Title

Conventional Commits style, matching branches, commits and PRs: `feat(ball): roll and stop on the green`, `chore: …`, `fix: …`, `docs: …`, `test: …`, `refactor: …`. The scope is optional and names the game area. Spikes and experiments use `chore:` plus the `spike` label. Never prefix or tag anything with the assistant's name.

## Labels and board

- One type label: `enhancement` (feat), `fix`, `chore`, `documentation` (docs).
- Area and spike labels when they exist.
- `blocked` when the ticket waits on design or a decision; the milestone session doesn't start it until Alberto removes the label.
- Assign to `AlbertoHdezCerezo`.
- Set the milestone.
- Board statuses: Backlog → Ready → In progress → In review → Done. A ticket enters Ready only when its How is written and agreed.

## Size

One ticket = one PR-sized change where possible. Split larger work into several tickets in the same milestone and link them under Related.

## Creating it

Use the repository-scoped REST API:

```bash
gh api repos/AlbertoHdezCerezo/a-minigolf-game/issues \
  -f title='feat(ball): roll and stop on the green' \
  -f body="$(cat ticket.md)" \
  -F milestone=1 \
  -f 'labels[]=enhancement' \
  -f 'assignees[]=AlbertoHdezCerezo'
```

Report the issue's link to Alberto after creating it.
