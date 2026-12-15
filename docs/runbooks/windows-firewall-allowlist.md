# Runbook: per-IP Windows Firewall allowlists for unauthenticated local APIs

**Public example.** Every value is a placeholder.

**Problem.** Local AI services such as an LLM server or an image-recognition API often listen on all interfaces and have no login. On a network you don't control, anyone on the same Wi-Fi can use them. Mesh ACLs can't help there, because that traffic never touches the mesh. The host firewall has to be the gate.

**Goal.** Each such API accepts connections only from the specific hosts that call it, whichever network they arrive on, and nothing else can reach it.

**Placeholders:** `<PORT>`, `<CALLER_IPS>` (the mesh and direct-link addresses of the hosts that are allowed in), `<RULE_NAME>`.

**Binding rules for this host:** never reset the firewall to defaults; never disable rules in bulk; run the baseline check script after every change; take an export first.

---

## Prechecks (read-only)

1. `[workstation PowerShell admin]` Export the current firewall policy, so any change can be undone.

```powershell
netsh advfirewall export "C:\baseline\firewall-<date>.wfw"
```

2. `[workstation PowerShell admin]` See what listens on the port and which program owns it. `0.0.0.0` or `::` means it's reachable from every network unless the firewall stops it.

```powershell
Get-NetTCPConnection -LocalPort <PORT> -State Listen | ForEach-Object { [pscustomobject]@{ Local = $_.LocalAddress; Program = (Get-Process -Id $_.OwningProcess).Path } }
```

3. `[workstation PowerShell admin]` Find every enabled inbound **Allow** rule that already covers the port or the program, with its remote addresses. The script in [`examples/windows-firewall-allowlist.ps1`](../../examples/windows-firewall-allowlist.ps1) does this read-only by default.

```powershell
.\windows-firewall-allowlist.ps1 -Port <PORT> -AllowFrom <CALLER_IPS>
```

*Expected:* a list of rules. Any **Block** rule wins over every Allow rule, so stop and investigate if one appears.

## Steps

1. **Add the narrow rule first,** so the legitimate callers never lose access.

```powershell
.\windows-firewall-allowlist.ps1 -Port <PORT> -AllowFrom <CALLER_IPS> -Name "<RULE_NAME>" -Apply
```

2. **Narrow the broad rules instead of deleting them.** Windows shows its "Allow this app?" prompt when an app has no active allow rule, and clicking Cancel there creates **block** rules that cut off the legitimate callers too. Narrowed rules stay active and keep the prompt away.

```powershell
Get-NetFirewallApplicationFilter | Where-Object { $_.Program -eq '<PROGRAM_PATH>' } | Get-NetFirewallRule | Where-Object { $_.Direction -eq 'Inbound' -and $_.Action -eq 'Allow' } | Set-NetFirewallRule -EdgeTraversalPolicy Block -RemoteAddress <CALLER_IPS>
```

**Gotcha:** rules that Windows created from its "Allow this app?" prompt have edge traversal set to *Defer to user*, and Windows refuses to add a remote-address condition to them ("'Defer to user' setting can only be used in a firewall rule where program path and TCP/UDP protocol are specified with no additional conditions"). Edge traversal only concerns traffic arriving through NAT traversal from the internet, so setting it to **Block** in the same command fixes the error without affecting the mesh or the LAN.

3. **Containers count too.** A port published by Docker Desktop is held by Docker's backend process, and Docker may have its own broad allow rules. Run the audit against that program as well.

## Verify

- **Positive:** from each allowed caller, the API answers.
- **Negative, on the mesh:** from a device that isn't allowed, the API times out.
- **Negative, off the mesh:** from a device on the same Wi-Fi with the mesh turned off, the workstation's Wi-Fi address times out too.
- The baseline check script passes, with a new check added for this port.

## Rollback

```powershell
Remove-NetFirewallRule -DisplayName "<RULE_NAME>"
```

Re-open narrowed rules with `Set-NetFirewallRule -RemoteAddress Any`, or import the export from the prechecks.

## Follow-up: audit everything inbound

The same audit across all enabled inbound Allow rules found several apps that had opened listeners nobody used (vendor utilities, casting and remote-assistance features). They were disabled one by one, each followed by the baseline check, rather than with a bulk "disable everything" preset.

## Not verified

- If the router isolates Wi-Fi clients from each other, the off-mesh negative test would time out for that reason alone. Test from a wired device on the same network if one exists.
