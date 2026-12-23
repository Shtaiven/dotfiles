---
description: find bugs in the branch's changes [low|medium|high] [--fix] [--comment] [mr|pr|branch|range|path]
---

Review code changes for correctness bugs.

Arguments: "$ARGUMENTS"

## Arguments

- `low`, `medium` or `high`: how thorough to be. Default `medium`.
- `--fix`: apply the findings to the working tree afterwards. Without it, do not edit any file.
- `--comment`: post the findings on the merge or pull request. Without it, do not post anything.
- Whatever is left is the target.

## 1. Get the diff

- No target: the commits since the merge base with the default branch of `origin`, plus staged, unstaged and
  relevant untracked changes.
- `!123` or a GitLab URL: `glab mr view` and `glab mr diff`. A GitHub URL: `gh pr view` and `gh pr diff`.
  For a bare number, use the one that fits the `origin` remote.
- A range such as `main...feature`: that range. A branch: its commits since the default branch.
- A path: the changes to it, or its current code if it has none.

Do not check out another branch. If the diff is empty, say so and stop.
Read the `AGENTS.md`, `CLAUDE.md` and `REVIEW.md` files that apply to the changed files.

## 2. Find

Launch `general` subagents in parallel, in a single step. They start without context, so give each one the
repository path, how to get the diff, the intent of the change, the project rules that apply, and its angle.
Tell them to read the code around the diff, and not to edit files or post anything.

- `low`: no subagents, go through the diff yourself.
- `medium`: angles 1 to 3.
- `high`: all angles.

1. Line by line: wrong conditions, off by one, null or missing values, wrong variables, error handling,
   resources and concurrency.
2. Effects elsewhere: callers, implementations, configuration, serialized data and tests that rely on what changed.
3. What was removed or moved: guards, cases, validation or behavior that got lost.
4. Security: untrusted input, injection, secrets, permissions, unsafe paths.
5. Project rules and language pitfalls: clear violations of the rules files, and traps of the languages and
   libraries used.

Each finding needs the file and line, and the concrete input or state that leads to the wrong result.

## 3. Verify

Wait for all subagents, then merge duplicates. Check every candidate against the actual code yourself. Drop it if
you can't describe how it fails, if something else already prevents it, or if a linter or compiler would catch it.
At `low`, keep only what you are certain of. At `high`, keep plausible ones too and mark them as unconfirmed.

Leave out style, and bugs that were there before the change, unless they are security problems.

## 4. Report

List the findings by severity, most severe first. For each: `path:line`, the problem in one sentence, how it fails,
and the suggested fix. If there are none, say so plainly and mention what you could not check.

With `--comment`, post them on the request with `glab` or `gh`. With `--fix`, apply the confirmed ones, run the
relevant tests or checks, and say which you fixed and which you skipped. Do not commit.
