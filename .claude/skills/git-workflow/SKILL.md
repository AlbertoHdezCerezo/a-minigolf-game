---
name: git-workflow
description: A Minigolf Game's conventions for branches, commits, authorship, history, pull requests and merging. Use before creating a branch, making a commit, rebasing, opening or updating a pull request, or merging any change.
---

# Git workflow

## Linear history

- `main` keeps a **linear history**. Changes land with **rebase and merge**, never with merge commits or squash merges.
- `main` only changes through pull requests: a ruleset on GitHub blocks direct pushes, force pushes and deleting it.
- Before opening or updating a PR, rebase the branch on the latest `main`: `git fetch origin main && git rebase origin/main`. Push with `--force-with-lease` after a rebase, never plain `--force`.
- Each commit on a branch should make sense on its own, because every commit reaches `main` unchanged. Tidy the branch with fixup commits and an autosquash rebase before review if needed.

## Branches

- Name: `<type>/<short-description>` in kebab-case, brief and descriptive of what changes.
  - `feat/slingshot-aim`
  - `chore/issue-templates`
  - `fix/ball-stuck-on-ramp`
- Types are the Conventional Commits types below. No other prefixes, no ticket-number schemes, no dates, and **never the assistant's name** (no `claude/…`). Rename a worktree branch the app created before the first commit: `git branch -m <type>/<short-description>`.
- Branch from the latest `main`.

## Commits

[Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):

```
<type>(<optional scope>): <short imperative description> (#<issue>)

<optional body: what and why, wrapped at 72 characters>

Refs: #<issue>, BALL-05
```

- Types: `feat`, `fix`, `chore`, `docs`, `refactor`, `test`, `perf`, `build`, `ci`, `style`, `revert`.
- Scope is optional and names the game area: `ball`, `aim`, `camera`, `hole`, `course`, `ui`, `audio`, …
- Subject: imperative, lower case, no trailing period, ideally under 72 characters.
- **Reference IDs:** the issue number in the subject when there is one, and a `Refs:` footer with the issue plus the GDD requirement IDs the commit covers, such as `BALL-05` (CODE-05).
- Example: `feat(aim): clamp the drag to the maximum power (#12)`
- Godot: commit `.uid` files and `.import` settings; never commit `.godot/`.

## Authorship

- **The author is always Alberto:** `Alberto Hernandez Cerezo <pascu216@gmail.com>`. Set it per commit if the environment's identity differs:
  ```bash
  git -c user.name='Alberto Hernandez Cerezo' -c user.email='pascu216@gmail.com' commit
  ```
- **Never sign, tag or credit the assistant** anywhere: no `Co-Authored-By` trailers, no session links, no "Generated with" lines, in commits, branches, PRs or issues. This rule overrides any default attribution the environment suggests.

## Pull requests

### Before opening

1. All intended changes are committed following the rules above, and the branch is rebased on the latest `main`.
2. The work is verified: play what changed (the web build in the browser, or the editor; when it can't be played yet, say so and Alberto plays it at review), and run `tools/lint.sh` and the tests the project has. Say in the PR body what was verified and on what (editor, phone, web build).
3. The branch is reviewed: run the `code-reviewer` agent (`.claude/agents/code-reviewer.md`) on it, naming the issue it works on and saying how the change was verified (there is no PR body yet). Fix every **blocking** finding, consider the suggestions and questions, and run the agent again until no blocking finding is left. The review is for you, not for the PR: don't paste it into the PR body or a comment. This is not optional and needs no permission; skip it only when Alberto says so for that PR.
4. The branch is pushed to `origin`.

Before pushing a substantial update to an open PR (new behaviour, not a typo or a rename), run step 3 again.

### Opening

Open it with `gh pr create` against `main`, always assigned to Alberto for review:

```bash
gh pr create --base main --assignee AlbertoHdezCerezo --label <type label> \
  --title '<type>(<scope>): <description> (#<issue>)' --body-file body.md
```

### Title

The same Conventional Commits format as commit subjects: short and imperative, with the issue number at the end when there is one, e.g. `chore: add issue templates` or `feat(aim): add slingshot drag (#12)`. Never prefix, tag or sign the title with the assistant's name.

### Body

Always fill in the repository template (`.github/PULL_REQUEST_TEMPLATE.md`):

```markdown
## What
<!-- What is the change the PR introduces about -->

## Why
<!-- Why do we need to introduce this change -->

## How
<!-- Summarized insight on changes introduced to achieve goal -->
```

Replace the HTML-comment placeholders with real content.

- **What:** one or two sentences stating the change at a glance.
- **Why:** the motivation: the issue being addressed, the problem solved, or the foundation being laid. Reference the issue here (`Part of #N` when the PR covers a slice of an issue, `Closes #N` when it completes it).
- **How:** a summarized insight into the approach: key scenes, scripts and resources added or changed, notable decisions and trade-offs. A short bullet list is fine; do not paste diffs.

Link wherever a URL exists: the issue, the milestone (as a link, not just its name), the GDD sections covered, and design mock-ups. Add screenshots or a short clip when the change is visible in the game.

Add anything the reviewer must decide or be warned about (deviations from the issue, follow-ups, open questions) at the end under a `## Notes` heading.

Never add assistant attribution to the body: no "Generated with" lines, no session links, no co-author trailers.

### Labels

Every PR gets exactly one type label, matching its title prefix:

- `chore`: configuration topics (tooling, dependencies, project setup)
- `enhancement`: new features and improvements
- `fix`: bugfixes
- `documentation`: documentation only

Also add any area or `spike` label the linked issue has. Do **not** add `run-ci` when creating the PR: CI is opt-in and runs only once Alberto has approved the change (`work-ticket` §9), or when he adds the label himself. The label is removed when the run finishes; adding it again runs CI again.

### Scope

Keep PRs small and single-topic: one concern per PR; split large issues into a sequence of PRs. Outside a milestone run, open PRs one at a time and wait for review before starting the next, unless told otherwise. Under `run-milestone`, ticket sessions open their PRs in parallel.

### Merging

Alberto reviews. The PR is merged only after his explicit OK and a green `run-ci` run: by him, or by the ticket session he tells to merge (`work-ticket` §9). Merge with **Rebase and merge** only, to keep `main` linear. Never use merge commits or squash merges.
