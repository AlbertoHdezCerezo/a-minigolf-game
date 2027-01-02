---
name: work-ticket
description: Take one A Minigolf Game ticket from plan to merge, in its own session - plan, Alberto's approval, build, tests, game test, code review, PR, Alberto's review, CI and merge, then report to the milestone session. Use when a session is started for a ticket, or when asked to implement a ticket.
---

# Work ticket

One session works on one ticket, in its own worktree, and stops at two gates where Alberto decides: the **plan** and the **review**. Nothing is built before the plan is approved, and nothing is merged before Alberto says so.

**Talk briefly.** Short plain sentences, and a code snippet instead of a paragraph of detail. Give more only when Alberto asks.

**Authorship.** Alberto is the author of every commit; no assistant attribution anywhere, in commits, PRs or issue edits, whatever the environment suggests (`git-workflow` › Authorship).

## 1. Start

- Read the ticket, every GDD section it links (`docs/gdd/`), the tickets it depends on and their merged PRs, and the `code-quality` skill.
- Rename the worktree branch to `<type>/<short-description>` (`git-workflow`) and rebase it on the latest `origin/main`.
- The ticket stays in **Backlog** on the [project board](https://github.com/users/AlbertoHdezCerezo/projects/9) while you plan. Move it by setting its Status field (`gh project item-edit`).

## 2. Plan (gate 1)

Write the ticket's **How** as the plan:

- A few short paragraphs in plain words: what changes, how the pieces work together, what the player will see.
- Short typed GDScript snippets for the detail: public methods and signals, the scene tree, a Resource's fields, a usage example.
- Start from the sketch already in the How (agreed during the architecture review); keep what still fits, change what doesn't, and say what changed and why.
- Name the libraries in `lib/` the plan builds on. A new part of the game is a `Loop` with its transitions in `Game`; its input comes in through a `LoopController`; anything dragged is a `Draggable` given its router (`code-quality` §4 and §11, ARC-11, ARC-17).
- Say how each **Done when** item will be checked, and the tests by level (unit, simulation, scene).
- If the GDD is missing something, contradicts itself or doesn't fit, ask Alberto: the GDD is fixed first, not worked around.

Show the plan to Alberto in chat and wait. On his OK, write it into the issue's How (`write-ticket`) and move the ticket to **Ready**.

## 3. Build

Move the ticket to **In progress**.

- Follow the plan, the GDD and the `code-quality` skill. If the plan has to change on the way, tell Alberto before going on.
- Commit as you go (`git-workflow`): Conventional Commits, the issue number in the subject, and the requirement IDs in the `Refs:` footer. GDD CODE-05 also puts them in each class's `##` doc comment and in test names.
- Stay inside the ticket. Work you notice outside it goes to Alberto as a proposed ticket, not into this branch.

## 4. Check

All of these pass before review:

```bash
tools/lint.sh       # gdformat and gdlint
tools/test.sh       # every test, headless
# Once project.godot exists. Godot exits 0 even on script errors, so check its output;
# each line succeeds only when no error is printed:
! godot --headless --path . --import 2>&1 | grep -E "ERROR|Parse Error"
! godot --headless --path . --fixed-fps 60 --quit-after 120 2>&1 | grep -E "ERROR|Parse Error"
# The level editor is an app of its own: run it too when the change touches it or what both use.
! godot --headless --path . --fixed-fps 60 --quit-after 120 res://scenes/core/editor/level_editor/level_editor_loop.tscn 2>&1 | grep -E "ERROR|Parse Error"
```

## 5. Game test

Play what changed, as a player would:

- Export and serve the web build (`tools/web.sh`, once it exists), open it in the in-app browser at a phone size, and play: drag to aim, shoot, turn the view, reset.
- Check each **Done when** item and take screenshots (or a short clip) for the PR.
- Before the web build exists, run the scene headless and say what you checked, and write "not played yet: Alberto plays it in the editor at review" in the commit messages, for the code reviewer, and in the PR body, with what he should try.
- When the ticket asks to explore options with Alberto (particles, colours, the look of something), build them side by side in a debug scene, share screenshots, and iterate on his feedback until he picks one.

## 6. Code review

Run the `code-reviewer` agent on the branch (`git-workflow`, step 3). Fix every **blocking** finding, consider the rest, and run it again until nothing blocking is left.

## 7. Pull request

Rebase on `origin/main`, push, and open the PR (`git-workflow`): What/Why/How, `Closes #<issue>`, screenshots, what was verified and how. Move the ticket to **In review**. Tell Alberto in two or three lines what to look at and how to play it.

## 8. Alberto's review (gate 2)

Answer his comments in this session; push fixes (run the code reviewer again for anything substantial) and tell him what changed. Repeat until he says it's good to merge.

## 9. Merge

Only after Alberto's explicit OK in this session:

```bash
git fetch origin main && git rebase origin/main   # if main moved: push --force-with-lease
gh pr edit <pr> --add-label run-ci                # CI is opt-in
# Wait for the run the label started: the newest CI run of the branch, created after the
# label was added (earlier `labeled` runs, from the type label, were skipped).
gh run list --workflow CI --branch <branch> --event pull_request --limit 1 \
  --json databaseId,createdAt,status
gh run watch <run id> --exit-status               # must be green; fix and repeat if not
gh pr merge <pr> --rebase                         # no --delete-branch: main is checked out elsewhere
git push origin --delete <branch>
```

If CI fails, fix it on the branch, tell Alberto what was wrong, and run CI again. Never merge red, and never merge without his OK.

## 10. Report

Move the ticket to **Done** and end your turn with one line. The app passes a session's last message to the milestone session that started it:

> Merged #<issue> via PR #<pr>: <one-sentence summary>. Follow-ups: <none, or proposed tickets>.

The milestone session checks the merge and archives this session.
