---
description: clean up the changed code without changing what it does [mr|pr|branch|range|path]
---

Look for cleanups in changed code and apply them. What the code does must stay the same. This is not a search for
bugs: if you come across one, mention it at the end and leave it.

Target: "$ARGUMENTS"

## 1. Get the diff

Without a target, take the staged, unstaged and relevant untracked changes. If there are none, take the commits since
the merge base with the default branch of `origin`. Otherwise use the given path, range, branch, or merge or pull
request (`glab mr diff`, `gh pr diff`). Edits go to the working tree, so if the target is not what is checked out,
only report the cleanups.

If the diff is empty, say so and stop. Read the `AGENTS.md` and `CLAUDE.md` files that apply to the changed files.

## 2. Look for cleanups

Launch four `general` subagents in parallel, in a single step. For a diff of a few lines, go through the angles
yourself instead. They start without context, so give each one the repository path, how to get the diff, the intent
of the change, the project rules that apply, and its angle. Tell them to only report, and not to edit files.

1. Reuse: new code that does what a helper, type or constant in the repository or an existing dependency already
   does. Search for it, and name what to use instead.
2. Simplification: needless state, parameters, branches, nesting or abstraction, repeated code, dead code, and
   comments that only repeat the code.
3. Efficiency: repeated or needless work, sequential steps that could run together, reading more than is needed,
   and things that are never released.
4. Level: special cases on top of shared code where the shared code should change, logic in the wrong layer, and
   details that leak through an interface.

Each suggestion needs the file and line, what it costs as it is, and the concrete change.

## 3. Apply

Wait for all subagents, merge duplicates, and check each suggestion against the code. Skip what would change
behavior, reach far beyond the diff, or trade clarity for fewer lines. Apply the rest in the style of the code
around it, and keep the user's other changes as they are.

Run the relevant tests, type checks or linters. If something fails because of a cleanup, fix or undo that cleanup.

## 4. Report

Say briefly what you changed, what you skipped and why, and the result of the checks. Do not commit.
