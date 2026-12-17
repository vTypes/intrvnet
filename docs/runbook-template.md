# Runbook template

Every change to intrvnet is planned in this format before anything runs. A runbook has to let a tired person at 2 a.m., or a future me with no context, follow it, stop safely at any step, and put things back the way they were.

This is the public version of the structure the private runbooks use. Every host name, address, port, version, account and schedule in it is a placeholder or a made-up example.

**Contents:** [1. Structure](#1-structure) · [2. Index](#2-index-template) · [3. Phase](#3-phase-template) · [4. Closing part](#4-closing-part-acceptance-operations-failures) · [5. Authoring rules](#5-authoring-rules) · [6. Checklists](#6-checklists) · [Appendix: migration example](#appendix-example-phase-map-for-a-hardware-migration)

---

## 1. Structure

A small change is one phase in one file. A large one (a new service stack, a mesh VPN migration, replacing a host) is a **runbook pack**:

| File | Holds |
|---|---|
| Index | 2.0 How to use · 2.1 Current state · 2.2 Known values and placeholders · 2.3 Decision register · 2.4 Network and security changes · Phase map |
| Part 1, Part 2, … | The phases in execution order, each part short enough to read in one sitting |
| Closing part | Acceptance tests, operations changes, failure playbook changes, changelog |

Every file opens with one status line:

> **Written:** `<DATE>` · **Status:** draft / reviewed / rehearsed / in progress (Phase `<N>`) / done · **Scope:** one sentence on what changes and what doesn't.

---

## 2. Index template

### 2.0 How to use

**Host prefixes.** Every command block names where it runs, so nothing gets pasted into the wrong terminal.

| Prefix | Where |
|---|---|
| **[nas ssh]** | SSH session to the NAS from the admin host |
| **[workstation PowerShell admin]** | PowerShell as Administrator on the GPU workstation |
| **[agent-host zsh]** | Terminal on the agent host |
| **[nas web UI]** | The NAS management page, reached over the mesh |
| **[mesh admin console]** | The mesh VPN's admin console |
| **[phone]** / **[tablet]** | The device itself |

**Blocks.** A block tagged `sh` or `powershell` holds exactly one command, because multi-line pastes break some shells. Blocks tagged `text`, `json` or `yaml` are file or field contents.

**Placeholders.** `<CAPITALS>` are filled in once and recorded in 2.2. Lower-case ones like `<archive>` come from the previous command's output. Never run a command that still contains either.

**Phase format.** Goal · Depends on · Time · Downtime · Blast radius · Reversible · Stop if · Prechecks · Backup · Steps · Verify · Rollback · Not verified · Sources ([section 3](#3-phase-template)).

**Binding rules.** Standing rules from earlier runbooks, repeated by name so they're on the page during the change. For example:

- Run the workstation's baseline check script after any Windows change.
- Update the AI agent only through its own updater; never install over it with the package manager.
- Services are reachable over the mesh only. Nothing is port-forwarded.
- The NAS runs no agents.

**Rules for this change only.** Temporary rules for the length of the work, such as: "From the start of cutover until acceptance passes, the old host stays powered on and unchanged except for the steps named here."

### 2.1 Current state

What exists today, how we know, and a read-only command that proves each row. Nothing is planned from memory.

| # | Component or role | State | Evidence | Read-only check |
|---|---|---|---|---|
| 1 | `<service>` on the NAS | Running | `[Verified <DATE>]` health report | **[nas ssh]** `<status command>` |
| 2 | `<scheduled job>` | Enabled | `[Owner-reported]` | **[nas ssh]** `<list timers>` |
| 3 | Anything the docs missed | — | — | Found by the inventory phase |

Evidence tags, used everywhere a fact is stated:

| Tag | Meaning |
|---|---|
| `[Verified <DATE>]` | Output was seen and matched the expected value on that date |
| `[Owner-reported]` | Reported by the operator, not independently checked |
| `[Unverified]` | Assumed or taken from documentation; a test is listed under Not verified |

### 2.2 Known values and placeholders

**Known:** values already decided, each with its source.

| Thing | Value | Source |
|---|---|---|
| NAS mesh address | `100.64.0.10` (made-up example) | Mesh admin console |
| `<SERVICE>` port | `<PORT>` | Port registry |

**Placeholders:** values that don't exist yet, and the step that fills each in.

| Placeholder | Meaning | Filled in at |
|---|---|---|
| `<NEW_HOST_IP>` | Mesh address the new host gets when it first joins | Phase 2, step 8 |
| `<BACKUP_ID>` | Snapshot ID the backup step prints | Phase 1, step 4 |

### 2.3 Decision register

Open choices are listed, not made silently. Phases are written to work with the placeholder until a decision is made, and the register says which phases each decision changes.

| ID | Decision | Options | Recommendation | Cost | Phases |
|---|---|---|---|---|---|
| D1 | Migration method | Vendor migration tool · clean install + selective restore | Clean install: the host is low-trust, so it should start from a known state | About 2 h more hands-on time | 2–4 |
| D2 | Keep the old host after cutover? | Sell now · keep through the soak as the rollback | Keep through the soak | Resale value later | 1, 7, 8 |

**Conflicts found.** When two docs disagree, or a doc disagrees with the vendor's documentation, the conflict and the resolution are written down instead of one side being picked quietly.

| ID | Conflict | Resolution used |
|---|---|---|
| C1 | An older runbook hard-codes a network interface name that is different on the new hardware | Read the interface names on the new host with a read-only command before any step uses them |

### 2.4 Network and security changes

Required whenever the runbook touches access.

- **Port registry:** rows added, changed or retired.
- **Access matrix:** who reaches what, on which port, and the test that proves it.

| From | To | Port | Allowed | Proven by |
|---|---|---|---|---|
| Admin client | NAS web UI | `<PORT>` | Yes | Policy test (accept) + manual check |
| Agent host | NAS SSH | `<PORT>` | No | Policy test (deny) + connection refused |

- **Mesh policy:** the complete updated policy, a one-line summary of the diff, and at least one accept test and one deny test for every new rule. A policy edit that breaks a test is rejected before it saves.
- **Host firewall:** rule changes, plus the audit script's output before and after.

### Phase map

| # | Phase | Host | Time | Downtime | Depends on | Part |
|---|---|---|---|---|---|---|
| 0 | Inventory and baselines (read-only) | `<host>` | 45 min | None | — | 1 |
| 1 | `<phase>` | `<host>` | `<estimate>` | `<what, how long>` | 0, D1 | 1 |

**Recommended order:** 0 → 1 → …, with one sentence for any phase moved earlier than its number.

**Sources:** official documentation used, with the date each was read.

---

## 3. Phase template

Copy this block once per phase.

### Phase `<N>` — `<title>`

**Goal:** one sentence describing what is true when the phase is done, worded so Verify can test it.

**Depends on:** phases, decisions (D…) and parts that must be done first.

**Time:** estimate. **Downtime:** what stops working, for whom, and for how long. **Blast radius:** what breaks if this goes wrong, and the worst case. **Reversible:** yes / with a restore / no. Steps that can't be undone are marked ⚠ and come after a pause.

**Stop if:** a precheck doesn't match *Expected*, an unexpected prompt appears, a disk or SMART error shows up, downtime runs past the estimate, or the out-of-band path is lost. Stopping means going to Rollback.

#### Prechecks (read-only)

Nothing here changes anything. Record the output: Verify and Rollback compare against it.

1. **[nas ssh]** Confirm the storage pool is healthy and has room for the change.

   ```sh
   <read-only status command>
   ```

   *Expected:* `<what healthy looks like>`. If not, stop.

2. **[nas ssh]** Save a baseline health report.

   ```sh
   <health-report script> > <baseline file>
   ```

#### Backup

1. **[host]** Back up exactly what the change touches.

   ```sh
   <backup or export command>
   ```

   *Expected:* `<archive name and size>`.

2. **[host]** Read the backup back: list its contents or restore it to a scratch location. A backup that hasn't been read back doesn't count.

#### Steps

One change at a time. Each step says what it does, gives one command, what the output should say, and what to do if it doesn't.

1. **[host]** `<What this step changes, and why, in one sentence.>`

   ```sh
   <one command>
   ```

   *Expected:* `<output>`. *If different:* stop, or retry once, or undo step 1.

2. **[host]** Read the setting back. A setting isn't changed until it has been read back and matches. (One "disable" value turned out to mean the opposite; see [lessons learned](lessons-learned.md).)

   ```sh
   <read-back command>
   ```

3. ⏸ **Pause.** Steps after this point can't be undone without a restore. Re-read *Stop if* before continuing.

4. ⚠ **[host]** `<irreversible step>`

#### Verify

1. **Positive test:** what should work now works, from each client that should reach it.
2. **Negative test:** what should be blocked is still blocked. A client outside the allowlist is refused, the mesh policy tests pass, and the firewall audit shows no new inbound rules.
3. **No collateral damage:** the health report matches the baseline except for the intended change, and the logs show no new errors.
4. **Survives a restart,** if the change is meant to persist across one.

#### Rollback

**Trigger:** any *Stop if* condition, or a Verify failure that isn't fixed within `<N>` minutes.

1. **[host]** Undo this phase's changes in reverse order of Steps.
2. **[host]** Restore from the Backup step only if undoing the steps isn't enough.
3. Verify the rollback like a change: the prechecks' output matches the baseline again.

#### Not verified

- Anything assumed rather than tested, and how to test it later. Behavior that varies between versions is listed with the version it was checked on.

#### Sources

- Official documentation used, with the date read. Forum posts only for real-world behavior, labeled as community reports.

---

## 4. Closing part: acceptance, operations, failures

The last part of a pack covers everything that changes after the work is done.

- **Acceptance sheet:** numbered tests (A1, A2, …), each with the expected result and pass or fail, then a soak period with the previous state kept available for rollback.
- **Operations:** changes to backups and the restore drill, the update procedure for each stack, recurring checks (parity, disk health, free space, memory), and the secrets inventory (names only, never values).
- **Failure playbook:** one entry per failure (DNS down, a host down, the mesh down, power loss) giving the symptom, the first check, the fix, and the fallback that keeps people working in the meantime.
- **Docs to update:** architecture doc, port registry, access matrix, decision log, break-glass guide and health-report scripts.
- **Changelog:** what this runbook replaces in older docs.

---

## 5. Authoring rules

1. **Verify before writing.** Package and image names, flags, config keys, default ports, menu labels and version requirements are checked against official documentation before they go into a step. Nothing is invented: a value that isn't known yet becomes a placeholder.
2. **Mark uncertainty.** Every phase ends with *Not verified* and *Sources*.
3. **Don't decide for the operator.** Open choices go in the decision register with a recommendation and its cost.
4. **One change at a time.** Never two untested changes in a row.
5. **Binding rules stay binding.** Rules from earlier runbooks carry forward by name.
6. **Lean.** A "why" is one sentence. Refer back to an earlier section instead of repeating it.

---

## 6. Checklists

**Before starting**

- [ ] The whole runbook has been read; every placeholder this phase uses is filled in
- [ ] Backup taken and read back
- [ ] Out-of-band access works: a local console, or a second path that doesn't depend on what's changing
- [ ] The offline copy of the break-glass guide is current
- [ ] Enough time set aside for the estimate plus a rollback

**After finishing**

- [ ] Verify passed, including the negative tests
- [ ] Docs updated (section 4) and the decision log has an entry
- [ ] Not verified items moved to the open-items list
- [ ] Evidence tags in the current-state table updated with today's date

---

## Appendix: example phase map for a hardware migration

An abridged phase map for moving the AI agent host to new hardware (on the [roadmap](../README.md#roadmap); not yet run). It shows how a large change is split so every phase is small, tested and reversible.

| # | Phase | Time | Downtime | Depends on |
|---|---|---|---|---|
| M0 | Inventory and baselines (read-only): every role, file, scheduled job and setting on the old host | 45 min | None | — |
| M1 | Preparation: open decisions closed, delivery and return windows recorded | 30 min | None | D1, D2 |
| M2 | Clean setup of the new host alongside the old one; it joins the mesh with temporary access only | 2 h | None | M1 |
| M3 | Rehearsal: back up, transfer, restore to a staging location, then roll back | 40 min | Agent, 5–10 min | M2 |
| M4 | Cutover 1: agent runtime, relay and mesh identity | 60 min | Agent, 30–45 min | M3, 48 h with no other changes |
| M5 | Cutover 2: network and power roles | 30 min | Short | M4 |
| M6 | References: firewall rules, saved connections, client settings | 15–45 min | None | M4 |
| M7 | Acceptance tests, a planned power test, then a 7-day soak with the old host kept as the rollback | 60 min + 7 days | One planned restart | M4–M6 |
| M8 | Old host: retire or repurpose; its keys are revoked, not copied | 60 min | None | M7 |

**Rule for this change:** from the start of M4 until M7 passes, the old host stays powered on and unchanged except for the steps the runbook names.

Worked single-phase examples: [Pi-hole DNS filtering for the mesh](runbooks/pihole-dns-filtering.md) · [per-IP Windows Firewall allowlists](runbooks/windows-firewall-allowlist.md).
