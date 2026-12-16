---
name: run-milestone
description: Run an A Minigolf Game milestone from a parent session - start one ticket session per ready ticket (at most 3 at once), follow them, check each merge, archive finished sessions, keep the board current and close the milestone. Use when Alberto asks to run, kick off or continue a milestone.
---

# Run milestone

The milestone session is the parent. It does no ticket work itself: it starts one session per ticket, and each follows the `work-ticket` skill. Alberto talks to the ticket sessions directly for their plans and reviews.

**Talk briefly.** A status update is a few lines: what started, what merged, what waits on Alberto.

## Which tickets can start

A ticket is **startable** when:

- it is open, in the milestone, and has no session yet;
- every ticket in its **Depends on** line is closed with its PR merged into `main`;
- it has no `blocked` label (`blocked` waits on design or a decision; only Alberto removes it).

```bash
gh issue list --milestone '<milestone>' --state open --limit 200 --json number,title,labels,body
```

Start startable tickets in this order: the longest chain of tickets waiting on it first, then the ones that unblock game tests (the web build), then the rest.

## Starting ticket sessions

- **At most 3 ticket sessions at once.**
- **Never two that touch the same files**, even when neither depends on the other (`project.godot`, the same scene, the same config). Judge it from the tickets; when in doubt, wait.
- Start each with the app's session tool (`start_session`: a fresh session in its own worktree, named `t<issue>`; Alberto asked for this flow, so it starts at once), with a short brief:

  > Work ticket #<issue> (<title>) following the `work-ticket` skill. Milestone: <milestone>. It depends on <#…>, already merged.

- The ticket session moves its ticket on the [project board](https://github.com/users/AlbertoHdezCerezo/projects/9); the parent fixes the board if a session left it wrong.

## When a ticket session reports

When a ticket session ends a turn, the app continues this session with its last message.

- **Merged:** check it. The issue is closed, its PR is merged into `main`, and the board says Done. Then archive the session with the app's session tool (Alberto asked for this as part of the flow), and start whatever it unblocked.
- **Waiting on Alberto** (plan or review): nothing to do; mention it in the status update.
- **Stuck or failed:** tell Alberto what happened and what you suggest. Don't take over its work.
- **Follow-ups proposed:** write them up with Alberto (`write-ticket`) before adding them to the milestone.

## Closing

When every ticket but the `blocked` ones is Done, report to Alberto: what was merged, what is still blocked and why, and any follow-ups. Close the milestone only after Alberto's OK.
