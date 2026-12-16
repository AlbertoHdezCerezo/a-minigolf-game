---
name: plan-milestone
description: Define or update a GitHub milestone for A Minigolf Game following the project's What/Why template. Use whenever a new milestone is proposed, created, renamed or re-scoped.
---

# Plan milestone

A milestone is a release-sized goal that a set of tickets delivers together. Milestones are agreed with Alberto before they are created: propose first, create after he confirms.

## Description template

Every milestone description uses `.github/MILESTONE_TEMPLATE.md` (GitHub has no built-in milestone templates, so copy its two sections into the description):

```markdown
## What
One or two sentences: what this milestone delivers, as the player (or Alberto) would see it.

## Why
Why we want it now: the GDD goal and pillars it serves, and what it unlocks next.
```

### What
- Describe the result from the player's side ("Alberto can play three holes on his phone, pick a course and move between holes without a menu"), not a list of tasks.
- Name the scope boundary when it helps ("no score system, no editors").

### Why
- Tie it to the game design document: the milestone or goal the GDD defines and the design pillars it serves, by name, linking their sections.
- Say what it unlocks next (the next milestone, an experiment's answer, a playtest).
- Link wherever a URL exists: the previous or next milestone, the relevant GDD sections, related issues.

## Rules

- **Title:** short and descriptive, e.g. `Playable prototype`. No prefixes, no names of tools or assistants.
- **Due date:** always set one when there is a target.
- **Size:** a milestone fits in roughly one to three weeks of work. Bigger goals are split into consecutive milestones.
- **Order:** answer the riskiest questions first: experiments that decide how the game feels come before the content that depends on them.
- **Traceability:** every ticket in the milestone references the GDD sections it covers (see the `write-ticket` skill). Before closing the plan, check that everything the GDD puts in the milestone's scope has at least one ticket.
- **Links:** when a ticket or PR mentions a milestone, link it: `[Playable prototype](https://github.com/AlbertoHdezCerezo/a-minigolf-game/milestone/<number>)`.

## Creating it

Use the repository-scoped REST API:

```bash
gh api repos/AlbertoHdezCerezo/a-minigolf-game/milestones \
  -f title='Playable prototype' \
  -f due_on='2027-01-31T00:00:00Z' \
  -f description="$(cat description.md)"
```

Report the milestone's link to Alberto after creating it.
