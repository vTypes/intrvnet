# Architecture

Public version. Names, addresses, ports and versions are replaced by roles and placeholders.

## Constraints that shaped the design

- **I don't control the upstream network.** No admin access to the router, so no port forwarding, no VLANs and no router-level DNS. Everything the lab needs had to work on top of the network, not in it.
- **Mixed hardware.** A Windows GPU workstation, a macOS agent host and a Linux NAS, each chosen for what it does best.
- **Privacy and open source first, at low cost.** Paid or closed options were used only where no good open alternative existed.

## Trust zones

```mermaid
flowchart LR
  subgraph z0["Zone 0 · untrusted"]
    net["Internet"]
    lan["Upstream network"]
  end
  subgraph z1["Zone 1 · mesh, identity-gated by default-deny ACLs"]
    subgraph low["Low-trust compute"]
      agent["Agent host<br/>third-party plugin code"]
    end
    subgraph vault["Data vault · runs no agents"]
      data["Photos, documents, DNS"]
      egress["VPN-only egress container"]
    end
    subgraph gpu["GPU compute"]
      llm["LLM + ML APIs<br/>no built-in auth"]
    end
  end
  subgraph z2["Zone 2 · offsite (planned)"]
    bk["Append-only backups"]
  end

  lan -.->|"blocked by per-IP host firewall"| llm
  agent -->|"LLM API only"| llm
  data -->|"ML jobs over a direct cable"| llm
  egress -->|"encrypted tunnel, kill switch"| net
  data -.->|"restic, planned"| bk
```

## Controls

| Control | Where | What it prevents |
|---|---|---|
| Zero inbound ports; mesh-only remote access | All hosts | Anything on the internet reaching a service |
| Default-deny ACL grants with policy tests | Mesh | One compromised device reaching every port on every host; a bad policy edit being saved |
| Per-IP Windows Firewall allowlists; unused inbound rules disabled after an audit | GPU workstation | Devices on the upstream network, or other mesh devices, reaching APIs that have no login |
| VBS / Memory Integrity kept on; baseline check script after every change | GPU workstation | Silent drift during debloating and tuning |
| Low-trust agent host: no personal data, no NAS shell access, config versioned in Git, verified backup before updates | Agent host | A plugin or agent mistake reaching data or admin credentials |
| Key-only SSH, root login disabled | NAS | Password guessing; direct root access |
| NAS ignores mesh DNS and keeps its own upstream resolvers | NAS | The DNS filter going down and taking the NAS's own recovery tools with it |
| VPN-only egress via a gateway container sharing its network namespace; kill switch and leak test verified | NAS | A container's traffic leaving outside the tunnel |
| SnapRAID parity, nightly sync + scrub; nightly database/app backups | NAS | Single-disk loss; silent corruption; losing app databases |
| UPS with graceful shutdown | NAS, agent host | Unclean shutdowns during power cuts |
| Offline break-glass guide and read-only health reports | All hosts | Being unable to recover when the internet or an AI assistant is down |

## Data flows

- **Phone and glasses → agent host:** the smart-glasses app talks to the agent's relay, published only inside the mesh with TLS.
- **Agent host → GPU workstation:** LLM API calls. The host firewall accepts these only from the agent host and the NAS.
- **NAS → GPU workstation:** Immich's machine-learning jobs (faces, CLIP search, OCR) and paperless-gpt's LLM calls go over a private direct cable, with the mesh as the fallback. Immich falls back to the NAS's own CPU when the GPU is offline.
- **Every device → NAS:** photo, document and DNS traffic over the mesh, filtered by Pi-hole.

## Decisions

| Decision | Chosen | Over | Why |
|---|---|---|---|
| NAS operating system | Debian + OpenMediaVault + mergerfs + SnapRAID | TrueNAS, Unraid, the vendor OS | Open source; drives of any size can be added one at a time; each data disk stays readable on its own. Trade-off: parity is updated nightly, not in real time |
| Drive layout | Bay-numbered labels (`parity1`, `disk2`…) | Device letters | Labels survive reboots and tell you which tray to pull |
| DNS filtering | Pi-hole on the NAS with host networking, delivered as the mesh's DNS | Pi-hole on the agent host | Per-device query logs; keeps DNS off the low-trust box |
| Agent host trust | Treated as low-trust | Using it as a general admin box with keys | It runs third-party plugin code with user permissions |
| GPU traffic path | Direct cable, mesh as fallback | Wi-Fi only | Faster, keeps bulk traffic off shared Wi-Fi, works if the agent host is down |
| Workstation OS | Windows 11, debloated and hardened | Switching to Linux | GPU and app compatibility; risk managed with allowlists and a baseline check |
| Mesh control plane | Managed Tailscale now; self-hosted (Headscale or NetBird) evaluated next | Self-hosting from day one | One change at a time; migrate before the offsite node, which is hard to re-enroll remotely |
| Backups | Nightly local now; offsite restic, encrypted and append-only, next | Cloud sync | Parity isn't a backup; append-only protects against deletion by a compromised client |
