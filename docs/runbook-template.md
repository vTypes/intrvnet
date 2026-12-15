# Runbook template

Every change in intrvnet is written in this format before anything runs. The point is that a tired person at 2 a.m. (or a future me with no context) can follow it, stop safely, and undo it.

## Rules that apply to every phase

- **Host prefix on every block.** `[nas ssh]`, `[agent-host zsh]`, `[workstation PowerShell admin]`, `[mesh admin console]`, `[phone]`.
- **One command per code block.** Paste, read the output, compare it with *Expected*, then continue. Multi-line pastes break some shells.
- **Placeholders in `<CAPITALS>`** are filled in once and recorded at the top of the runbook. Never run a command that still contains one.
- **Order inside a phase:** read-only checks → backup → one change → verify. If *Verify* fails, roll back that one change. Don't stack a second change on an untested one.
- **Mark what isn't verified.** Version-sensitive facts are checked against official docs before they're written down; anything that couldn't be checked says so.

---

## Phase N — `<title>`

**Goal:** one sentence on what's true when this phase is done.

**Depends on:** earlier phases or decisions.

**Time:** estimate. **Downtime:** what stops working, and for how long. **Blast radius:** what breaks if this goes wrong.

### Prechecks (read-only)

1. `[host]` What to look at, and what the output should show. If it doesn't, stop.

### Backup

1. `[host]` Copy or export what the change touches, and where the copy goes.

### Steps

1. `[host]` One change.

```sh
<one command>
```

*Expected:* what the output should say.

### Verify

1. A positive test: the thing that should work now works.
2. A negative test: the thing that should be blocked is blocked.

### Rollback

1. `[host]` How to undo exactly this change, back to the state the prechecks recorded.

### Not verified

- Anything assumed rather than tested, and how to test it later.

### Sources

- Official documentation pages used, with the date they were read.
