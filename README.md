# intrvnet 

[![ci](https://github.com/vTypes/intrvnet/actions/workflows/ci.yml/badge.svg)](https://github.com/vTypes/intrvnet/actions/workflows/ci.yml)

**Privacy-first · Open-source-first · Zero-trust homelab** for self-hosted AI agents, local LLMs, ML-powered photo, video & document management, + network-wide DNS filtering. Designed to be modular, recoverable, future-proofed for growth, & network-hardened for peace of mind. 

Imagine a digital farmer tending to their own garden; working towards greener pastures :)

> **This is the public write-up.** Hostnames, addresses, real ports, software versions, schedules and account details are left out intentionally. Every example in this repo uses placeholders or made-up values.

## At a glance

- **Zero inbound ports.** The lab sits behind an upstream network I don't control. Nothing is port-forwarded; every device reaches every other device only over an encrypted WireGuard mesh.
- **Default-deny access.** Mesh ACLs allow specific device → port pairs and nothing else, and automated policy tests reject any edit that breaks an expected allow or deny.
- **Defense in depth.** Every service without its own login is also allowlisted per IP in the host firewall, so a mesh policy mistake doesn't open it.
- **Local AI, private data.** LLMs and photo/document machine learning run on my own GPU. No cloud AI sits in the data path.
- **Recoverable by design.** Parity-protected storage, nightly backups, UPS-backed power, and an offline break-glass guide for every host.
- **Disciplined changes.** Every change follows a runbook: read-only prechecks, backup, one change, verification, rollback.

## Architecture

![intrvnet architecture: untrusted upstream, WireGuard mesh with agent host, GPU workstation and NAS, roaming clients, how changes are run, and the roadmap](docs/images/intrvnet-architecture.png)

More detail, including trust zones and the reasoning behind each decision: [`docs/architecture.md`](docs/architecture.md).

## Stack

| Layer | Tools |
|---|---|
| Network and access | WireGuard mesh (Tailscale), default-deny ACL grants with policy tests, Windows Firewall allowlists (PowerShell), Pi-hole DNS filtering |
| Storage | Debian Linux, OpenMediaVault, mergerfs, SnapRAID parity, SMART monitoring |
| Applications | Docker / Docker Compose, Immich, Paperless-ngx + paperless-gpt, Jellyfin (in progress) |
| AI | LM Studio (local LLM inference), Immich machine learning on CUDA (Docker on WSL2), OpenClaw agent + OcuClaw for Even G2 smart glasses |
| Resilience | UPS-backed power, nightly database and app backups, nightly SnapRAID sync with scheduled scrubs |
| Operations | Markdown runbooks, read-only health-report scripts, Git for configuration history |

## Design principles

1. **Nothing exposed.** No port forwarding, no public endpoints. Remote access only over the mesh.
2. **Default-deny, everywhere.** Mesh ACLs, host firewalls and container networks all start closed and open per need.
3. **Defense in depth.** Two independent gates (mesh ACLs and host firewall) in front of every service that lacks its own authentication.
4. **Least privilege for AI agents.** The agent host runs third-party plugin code, so it's treated as low-trust: no personal data, no shell access to the NAS. The NAS runs no agents.
5. **Open source and privacy by default.** Open-source software where a good option exists; data stays on hardware I own.
6. **Recoverability > cleverness.** Every change has a rollback, and the recovery guide works without the internet or an AI assistant. (but it's good to be clever too :))

## How changes are made

Every change is written up as a phase before anything runs: goal, dependencies, blast radius, read-only prechecks, steps (one command each), verification, rollback, and what's still unverified. See the [runbook template](docs/runbook-template.md) (pack structure, evidence tags, decision register, phase format, checklists and an example migration plan) and two worked examples:

- [DNS filtering for a whole mesh with Pi-hole](docs/runbooks/pihole-dns-filtering.md)
- [Per-IP Windows Firewall allowlists for unauthenticated local APIs](docs/runbooks/windows-firewall-allowlist.md)

More: [`docs/lessons-learned.md`](docs/lessons-learned.md) covers mistakes and what changed because of them.

## Roadmap

- [ ] Migrate the agent host to a Mac mini M6 (24 GB) with a rehearsed cutover, rollback and a 7-day soak
- [ ] Sandboxed, least-privilege AI agent team
- [ ] Monitoring: Uptime Kuma checks on every service, with push alerts to my phone
- [ ] Single sign-on (Authentik or Authelia) in front of the self-hosted web apps
- [ ] Pi-hole high availability: a second resolver kept in sync with Nebula Sync
- [ ] Automated graceful shutdown on power loss: UPS signalling to every host, tested with a deliberate power-cut drill
- [ ] Offsite restic backups (encrypted, append-only, over the mesh) plus a cold-storage copy
- [ ] Scheduled restore drills: timed test restores with written RPO and RTO targets
- [ ] Self-hosted mesh control plane (Headscale or NetBird) with my own DNS and TLS certificates
- [ ] Jellyfin with Intel Quick Sync hardware transcoding
- [ ] Wake-on-LAN so the GPU workstation sleeps when idle

## Repository layout

```text
docs/
  architecture.md            trust zones, controls, design decisions
  runbook-template.md        the runbook format every change follows
  runbooks/                  worked examples with placeholders
examples/
  tailscale-acl.example.hujson     default-deny grants + tests (made-up hosts)
  windows-firewall-allowlist.ps1   read-only audit, optional narrow rule
  compose/                         Pi-hole compose file + .env.example
scripts/
  health-report.sh           read-only Linux host report
```

## What's intentionally not here

Real hostnames, IP addresses, subnets, ports, software versions, schedules, usernames, keys, tokens, account links and the private runbooks. The patterns are public; the map of my network isn't ;*

## License

[MIT](LICENSE)
