# Runbook: DNS filtering for a whole mesh with Pi-hole

**Public example.** Every value is a placeholder. The pattern works when you don't control the router: the mesh hands every device its DNS server, so filtering follows each device wherever it is.

**Design**

| Role | Where | Why |
|---|---|---|
| Primary filter | Pi-hole in Docker on the NAS, **host networking** | Always on, runs no agents; host networking shows each device's real mesh address in the query log |
| Delivery | Mesh admin console: global nameserver = `<NAS_MESH_IP>`, **Override DNS servers** on | Every mesh device uses it, at home or away, with no router access |
| NAS independence | The NAS doesn't take mesh DNS and keeps its own upstream resolvers | If Pi-hole is down, the NAS can still pull images and fix it |
| Escape hatches | Turn the mesh off on one device, or turn the override off from the admin console | Recovery when the filter is down, written down off-network |
| Redundancy (next) | Second Pi-hole on another device, lists synced with Nebula Sync | Both resolvers block the same things, so it doesn't matter which answers |

**Why not add a public resolver as the second nameserver:** the mesh client can query every global nameserver at once and take the fastest answer, so a plain public resolver would let ads through on whichever queries it wins.

**Placeholders:** `<NAS_MESH_IP>`, `<ADMIN_PORT>` (Pi-hole's web UI, moved off 80 because the NAS's own UI uses it), `<APPDATA>` (app data on the SSD, not the parity-protected data disks).

---

## Phase 0 — Prechecks on the NAS (read-only)

1. `[nas ssh]` Confirm the mesh address.

```sh
tailscale ip -4
```

*Expected:* `<NAS_MESH_IP>`.

2. `[nas ssh]` Make sure nothing holds port 53. Host networking binds Pi-hole directly on the NAS.

```sh
sudo ss -lntup | grep ':53 '
```

*Expected:* nothing. On Debian, `systemd-resolved`'s stub listener on `127.0.0.53` is the usual culprit; turn off only the stub listener with a drop-in (`DNSStubListener=no`) and check that the NAS still resolves names.

3. `[nas ssh]` Make sure `<ADMIN_PORT>` is free.

```sh
sudo ss -lntp | grep ':<ADMIN_PORT> '
```

*Expected:* nothing.

## Phase 1 — Make the NAS independent of its own filter

1. `[nas ssh]` Stop the NAS from taking the mesh's DNS settings.

```sh
sudo tailscale set --accept-dns=false
```

2. `[NAS web UI]` Give the NAS its own upstream resolvers on its network interface, then apply.

*Verify:* `getent hosts deb.debian.org` resolves.

## Phase 2 — Run Pi-hole

1. `[NAS web UI]` Create a compose stack from [`examples/compose/pihole.compose.yml`](../../examples/compose/pihole.compose.yml), with the values from `.env.example` filled in. Generate the admin password with `openssl rand -hex 16` and store it in a password manager.
2. `[nas ssh]` Wait for the health check.

```sh
docker ps --filter name=pihole --format '{{.Names}}  {{.Status}}'
```

*Expected:* `(healthy)`.

3. `[nas ssh]` Test resolving and blocking.

```sh
docker exec pihole dig @127.0.0.1 doubleclick.net +short
```

*Expected:* `0.0.0.0`.

## Phase 3 — Cut over the mesh

**Before this step,** write the escape hatches somewhere that doesn't depend on the mesh, such as a note on your phone.

1. `[mesh admin console]` DNS → add the global nameserver `<NAS_MESH_IP>`. **Copy it from the NAS rather than retyping it,** then compare it digit by digit.
2. `[mesh admin console]` Turn on **Override DNS servers**.
3. `[any mesh device]` Test straight away through the mesh's local resolver.

```sh
dig @100.100.100.100 example.com +short
```

*Expected:* an address. If it times out, turn the override off again and recheck step 1.

## Verify

- The Pi-hole query log shows queries from each device's own mesh address, not a single container address.
- `dig @100.100.100.100 doubleclick.net +short` returns `0.0.0.0`.
- Escape-hatch drill: with Pi-hole stopped, turning the mesh off on a phone restores browsing.

## Rollback

1. `[mesh admin console]` Turn off **Override DNS servers** and remove the nameserver.
2. `[NAS web UI]` Bring the Pi-hole stack down.
3. Revert the NAS's DNS changes from Phase 0 and Phase 1 if you made them.

## Lessons learned

- **A one-digit typo in the nameserver address took every device offline.** The mesh forwarded all lookups to an address where nothing answered. The fix is in Phase 3: copy the address, and test immediately after enabling the override.
- **Per-device query logs pay for themselves.** They show which device and app is generating tracker traffic, and which device isn't using the filter at all (for example, one whose VPN app sets its own DNS).
- **Ads served from the same domain as the content** (some video and social apps) can't be blocked at DNS level; a browser content blocker covers those.

## Not verified

- On some platforms the mesh client hands DNS to the operating system, which may not query all nameservers at once. With two synced Pi-holes it doesn't matter which one answers.
