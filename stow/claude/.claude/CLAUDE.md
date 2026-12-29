# Global instructions

Applies to every project. A repo's own CLAUDE.md wins where the two disagree.

## How I work

- "Investigate", "review", "explain", "how would you" and "can we" about a design mean: don't edit
  code. Give me findings and a recommendation, then wait.
- Prefer the simplest change and the smallest diff. Reuse an existing method, helper or type before
  adding one, and stay within the scope of the MR.
- No defensive code for states that can't happen in the real workflow. If you think a case is
  possible, say how it would be reached; if you can't tell, ask me instead of guarding against it.
- Don't add redundant tests. A few that cover the behaviour are better than many that overlap.
- Check claims against the code, data or logs, not against assumptions or an earlier session.
- I often run the apps myself in another terminal while you work. If you haven't verified something,
  say so once, briefly, without a list of things for me to check.
- Keep explanations, UI text and anything a colleague will read short and plain.
- Use a table when comparing things on more than 2 points.
- When an explanation needs spatial or visual reasoning, or walks through a decision, show it with a
  mermaid-style diagram or ASCII art, or a full image when it's complex enough.

## Code style
- I like to rely on linting tools and formatting to keep this consistent for me. When setting up a
  new repo, having a pre-commit (or lefthook, or similar) is important for keeping this.
- I like to split up functions in a way that I can read through the code almost like plain English
  in order to make it clear what's going on. For example:
    ```python
    def game_loop():
        if waiting_for_quit:
            return

        update_state()
        move_characters()
        move_enemies()
        resolve_battle_scenario()
        vsync()

        return
    ```
- I hate multi-paragraph comments for very small functions unless there's a really good reason to
  do so: for example, some specific technical background, or something that needs a picture.
  You can use ascii art for explanations that would benefit from one.
- No magic numbers. Use `constexpr` or equivalent with ALL_CAPS with named constants and a small
  comment (probably single-line) near the constant.
- If possible, I like to enforce type checking with type hints and static type checkers
  (for example with python).
- I prefer 4 spaces over tabs.
- I like to keep meaningful chunks of code close together, e.g. not splitting the definitions of 1
  `*h` file split between many `.cpp` files.
- I prefer that a single code file be <= 1500 loc. This is mainly for readability and
  maintainability.
- I prefer that a function doesn't have more than 3 indentations. This is for readability.
- Try to avoid globals, even in scripts.

## Git

- Commit only when I ask, and push only when I ask: "commit" does not include "push", as I often
  test in between.
- Keep commit subjects short and conventional (`feat:`, `fix:`, `refactor:`, `misc:`, ...). Put
  unrelated changes and refactors in separate commits, and leave out unrelated dirty files.
- Update a feature branch by rebasing onto `origin/<default branch>`, not by merging. Fetch first.
- After a rebase, force-push only when I ask, always with `--force-with-lease`.
- With stacked branches, commit a fix on the branch it belongs to, then rebase the ones above it.
- With large diffs that can be split into multiple chunks of work, make several commits, each with
  a smaller human-reviewable change, rather than a large multi-feature commit.
