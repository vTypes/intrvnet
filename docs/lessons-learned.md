# Lessons learned

Short, generic notes on things that went wrong (or nearly did) while building this lab, and what I changed. No hostnames, addresses or versions on purpose.

## 1. Read a "disable" back; don't trust the number you typed

A power-management tool documents `0` as "disabled" for a UPS shutdown threshold. On my machine `0` meant "act after zero minutes", and the host shut down within seconds of a deliberate power-cut test. The disabling value was `-1`.

**Practice now:** after any change that turns a safety or power feature off, read the setting back with the tool's own status command and compare it with what I intended. Treat the man page as a hypothesis and the observed behaviour as the answer.

## 2. Test the failure path on purpose, in a short window

The power-cut drill found two problems no amount of reading would have: a wrong threshold (above) and a missing auto-login after restart. The drill was planned to take a few minutes, with a written restore step, and it ran while nothing else was mid-change.

**Practice now:** every recovery claim in the docs ("restarts by itself", "shuts down cleanly") is marked unverified until a drill has proven it, and the roadmap lists the drill as its own item.

## 3. One mistyped address can take the whole mesh offline

A single wrong digit in the DNS server address made every device lose name resolution. See the [Pi-hole runbook](runbooks/pihole-dns-filtering.md): copy addresses instead of typing them, test immediately after enabling the override, and keep an escape hatch written down off the mesh.

## 4. Public write-ups only claim what's verified

While preparing this repository I found two lines in my own draft that described features I had planned but not yet proven. They were corrected before they went further. Every claim here should survive someone asking "show me".
