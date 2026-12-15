#!/usr/bin/env bash
# Read-only health report for a Debian-based host (NAS, Pi, backup node).
# It changes nothing. Keep its output private: it lists hostnames and listening ports.
#
# Usage: sudo ./health-report.sh [path-to-backup-success-marker]

set -u
MARKER="${1:-}"

section() { printf '\n== %s\n' "$1"; }

section "Host"
hostnamectl --static 2>/dev/null || hostname
uptime

section "Failed systemd units"
systemctl --failed --no-legend --plain 2>/dev/null || echo "systemctl not available"

section "Disk usage"
df -h -x tmpfs -x devtmpfs -x overlay 2>/dev/null

section "Memory"
free -h

if command -v smartctl >/dev/null 2>&1; then
  section "SMART overall health"
  for d in $(lsblk -dno NAME,TYPE | awk '$2 == "disk" {print $1}'); do
    printf '%s: ' "$d"
    smartctl -H "/dev/$d" 2>/dev/null \
      | awk -F': *' '/overall-health|SMART Health Status/ {print $2; found = 1} END {if (!found) print "n/a"}'
  done
fi

if command -v docker >/dev/null 2>&1; then
  section "Containers"
  docker ps --format '{{.Names}}\t{{.Status}}' 2>/dev/null || echo "docker not reachable (run with sudo)"
fi

if command -v snapraid >/dev/null 2>&1; then
  section "SnapRAID status (last lines)"
  snapraid status 2>/dev/null | tail -n 15
fi

section "Listening sockets"
ss -tulnH 2>/dev/null | awk '{print $1, $5}' | sort -u

if [ -n "$MARKER" ]; then
  section "Last backup marker"
  if [ -f "$MARKER" ]; then cat "$MARKER"; else echo "missing: $MARKER"; fi
fi
