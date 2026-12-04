---
name: hunk-review
description: |-
  Review diffs in live Hunk sessions.

  Inspect focus, navigate files and hunks, reload contents, and add inline notes and highlights.

  Fetch, address, and reply to the user's review comments.

  When to use:

  - User wants to iterate on feedback in a live hunk session.
license: MIT
metadata:
  category: software-development
---

# Hunk Review

## When to use

- User wants to iterate on feedback in a live hunk session.

## Load CLI Instructions

First, load and follow the installed CLI instructions:

```bash
hunk skill show hunk-review
```

- Hunk older than 0.24: ask the user to upgrade before continuing.
- `hunk` missing from PATH: ask the user to install it: https://hunk.dev/docs/start/install/
- Never launch the TUI; use non-interactive `hunk session` commands.

## Address User Comments

When asked to address review feedback:

1. **Find the session.** Run `hunk session list` or `hunk session get --repo . --json`.

   - Run from the repo root or pass its path to `--repo`.
   - Use an explicit session id if multiple windows match.
   - If no session exists, ask the user to open `hunk diff` in the target repo and retry.

2. **Fetch user notes.** Select `--type user`; the default list excludes them:

   ```bash
   hunk session comment list --repo . --type user --json
   ```

   - Read each note's id, summary, rationale, and file/line anchor.
   - Inspect JSON before parsing; do not assume field names or structure.
   - Use `--type all` to include agent notes and existing replies.
   - Avoid duplicate replies to addressed notes.

3. **Read the context.** Inspect the anchored code and surrounding hunks.

   - Use `hunk session review --repo . --include-notes --json` for diff structure and notes.
   - Add `--include-patch` only when raw unified diff text is needed.

4. **Address each note.** Keep edits scoped to the request and run relevant checks.

   - Never silently skip a note.
   - Explain disagreements, blockers, or why no code change is needed.

5. **Reply to each note.** Use the feedback reply format below; include what you verified:

   ```bash
   hunk session comment add --repo . --reply-to <note-id> \
     --summary "<STATUS>: <short outcome or blocker>" \
     --rationale "<body: explanation, checks, or question>"
   ```

   - Use the exact note id from `comment list` (e.g. `user:123`).
   - Replies inherit the parent's file and line; do not supply a new anchor.
   - Use `--focus` on the first reply to reveal agent notes and move the user's viewport.
   - Use `--focus` afterward only to steer the review.
   - Prefer one reply per note; batch replies with `hunk session comment apply --stdin`.

6. **Clean up.** Remove only your own stale agent notes:

   ```bash
   hunk session comment rm --repo . <comment-id>
   ```

   - Preserve user notes unless explicitly asked to remove them.
   - Agents cannot create or edit user notes.
   - `comment clear` requires `--yes`; `--all` (or `--include-user`) also clears user notes.
   - Replies do not delete original notes; preserve useful review history.

7. **Summarize.** List addressed ids, changes, checks, unresolved feedback, and disagreements.

   - Group note ids by status; list unaddressed notes separately.
   - Mention `{` / `}` to navigate annotated hunks.

## Feedback Reply Format

Use exactly one status and a useful summary, followed by a concise body when needed:

```text
STATUS: short outcome or blocker

Details, checks, or a specific question.
```

- `RESOLVED`: the request is addressed or the question answered; no further input is needed.
- `BLOCKED`: human input is needed to proceed; explain the blocker and ask a specific question.
- `SKIPPED`: explicitly optional feedback is intentionally omitted; explain the trade-off.
- Required feedback cannot be `SKIPPED`; use `BLOCKED` when a human decision is needed.
- Disagreements needing a decision are `BLOCKED`, not `SKIPPED`.
- Unattempted work gets no status reply; list it as outstanding in the final report.
- Claim `RESOLVED` only after completing the work; code changes are not always necessary.
- Include checks and verification limits; never imply tests passed unless they ran.
- Keep bodies short; use bullets for multiple changes, checks, or questions.
- Bodies are required for `BLOCKED` and `SKIPPED`; optional for self-contained `RESOLVED` replies.
- Put `STATUS: short summary` in `--summary` and the body in `--rationale`; omit absent bodies.
- Use the same format for batch replies via the `summary` and `rationale` fields.

Example resolved reply:

```text
RESOLVED: Reject empty account IDs

Added input validation and a regression test.
Checks: account validation tests passed.
```

Example blocked reply:

```text
BLOCKED: Need the intended behavior for archived accounts

Should archived accounts be excluded or returned with an inactive flag?
```

Example skipped reply:

```text
SKIPPED: Kept the optional helper extraction out of this fix

The duplication is small; extracting it would broaden the change.
```

## Review Safeguards

- Notes live only in the Hunk window; closing it discards them.
- Agent notes start hidden; `--focus` reveals them, and `a` toggles them in the TUI.
- New line-anchored notes need exactly one of `--old-line` or `--new-line`.
- Line numbers are 1-based.
- Batch items require `summary` and either `replyTo` or `filePath` with one anchor.
- Batch anchors: `hunk`, `hunkNumber`, `oldLine`, or `newLine`.
- Batch replies use only `replyTo` as their target; no file or anchor fields.
- Optional batch fields: `rationale`, `author`, `markup`.
- Hunk validates the full batch before applying it.
- Follow CLI instructions for navigation, reloads, highlights, markup, and session errors.
