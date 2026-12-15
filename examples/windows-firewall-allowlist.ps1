<#
.SYNOPSIS
    Audit, and optionally add, a per-IP inbound allowlist rule for a local service
    that has no authentication of its own (an LLM server, an ML API, a remote-desktop port).

.DESCRIPTION
    Read-only by default. It shows:
      - what is listening on the port, and which program owns it
      - every enabled inbound rule that covers the port or that program, with its remote addresses
    With -Apply, it adds one narrow Allow rule: TCP, the given local port, only the given
    remote addresses, all profiles, edge traversal blocked.
    It never deletes, disables or resets anything. Run it in an elevated PowerShell.

.EXAMPLE
    .\windows-firewall-allowlist.ps1 -Port 10030 -AllowFrom 100.64.0.21

.EXAMPLE
    .\windows-firewall-allowlist.ps1 -Port 10030 -AllowFrom 100.64.0.21,100.64.0.41 -Name "LLM API - agent host and NAS" -Apply

.NOTES
    Example addresses are made up. Export the policy first:
    netsh advfirewall export "C:\baseline\firewall-<date>.wfw"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateRange(1, 65535)][int]$Port,
    [Parameter(Mandatory)][string[]]$AllowFrom,
    [string]$Name = "Allowlist TCP $Port",
    [string]$Program,
    [switch]$Apply
)

function Show-Rules {
    param($Rules)
    if (-not $Rules) { Write-Host "  (none)"; return }
    $Rules | ForEach-Object {
        [pscustomobject]@{
            Rule    = $_.DisplayName
            Action  = $_.Action
            Profile = $_.Profile
            Edge    = $_.EdgeTraversalPolicy
            Remote  = (($_ | Get-NetFirewallAddressFilter).RemoteAddress -join ', ')
        }
    } | Sort-Object Rule -Unique | Format-Table -AutoSize
}

Write-Host "== Listening on TCP $Port"
$listeners = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if (-not $listeners) {
    Write-Host "  (nothing is listening right now)"
} else {
    $listeners | ForEach-Object {
        [pscustomobject]@{
            LocalAddress = $_.LocalAddress
            Program      = (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).Path
        }
    } | Format-Table -AutoSize
    if (-not $Program) {
        $Program = (Get-Process -Id ($listeners | Select-Object -First 1).OwningProcess -ErrorAction SilentlyContinue).Path
    }
}

Write-Host "== Enabled inbound rules that name port $Port"
$portRules = Get-NetFirewallPortFilter |
    Where-Object { $_.Protocol -eq 'TCP' -and $_.LocalPort -contains "$Port" } |
    Get-NetFirewallRule |
    Where-Object { $_.Direction -eq 'Inbound' -and $_.Enabled -eq 'True' }
Show-Rules $portRules

if ($Program) {
    Write-Host "== Enabled inbound rules for program $Program"
    $programRules = Get-NetFirewallApplicationFilter |
        Where-Object { $_.Program -eq $Program } |
        Get-NetFirewallRule |
        Where-Object { $_.Direction -eq 'Inbound' -and $_.Enabled -eq 'True' }
    Show-Rules $programRules
}

Write-Host "Any enabled Allow rule above with Remote 'Any' still lets every host in."
Write-Host "Any Block rule above wins over every Allow rule."

if ($Apply) {
    if (Get-NetFirewallRule -DisplayName $Name -ErrorAction SilentlyContinue) {
        Write-Warning "A rule named '$Name' already exists. Nothing was changed."
    } else {
        New-NetFirewallRule -DisplayName $Name -Direction Inbound -Action Allow -Protocol TCP `
            -LocalPort $Port -RemoteAddress $AllowFrom -Profile Any -EdgeTraversalPolicy Block | Out-Null
        Write-Host "Created '$Name' (TCP $Port from $($AllowFrom -join ', '))."
        Write-Host "Next: narrow the broad rules listed above with Set-NetFirewallRule -RemoteAddress, rather than deleting them."
    }
} else {
    Write-Host "Read-only run. Add -Apply to create the narrow rule."
}
