#!/usr/bin/env bash
# 06_audit_report.sh — Print a security and health report
#
# What it does, in simple words:
#   A read-only health check. It does NOT change anything on the
#   server — it only prints what it finds, so you can spot problems:
#     - who can log in, and who has sudo (admin) rights
#     - which ports are listening, and which program uses each one
#     - whether the firewall is on
#     - how full each disk is
#     - files anyone can write to (a security risk)
#     - the last failed SSH logins (someone trying to break in?)
#
# Usage:
#   bash scripts/06_audit_report.sh [--dry-run]
#   (No root needed to run it, but some details only show with sudo.)

set -euo pipefail

if [[ -t 1 ]]; then
    GREEN='\033[0;32m'
    RESET='\033[0m'
else
    GREEN=''
    RESET=''
fi

ok()   { printf '%b[OK] %s%b\n' "${GREEN}" "$*" "${RESET}"; }

if [[ "${1:-}" == "--dry-run" ]]; then
    echo "[DRY-RUN] This script only reads information — a dry-run prints the same report."
fi

section() {
    echo ""
    echo "=== $* ==="
}

echo "Linux Server Audit Report — $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo "Hostname: $(hostname)"

section "1. Users who can log in (shell is /bin/bash or /bin/sh)"
# getent passwd lists every account; we keep the ones with a login shell.
getent passwd | awk -F: '$7 ~ /bash|sh$/ {print $1 " (" $7 ")"}' || true

section "2. Sudo users (members of the sudo group)"
if getent group sudo >/dev/null 2>&1; then
    getent group sudo || true
else
    echo "No 'sudo' group found."
fi

section "3. Listening ports (ss -tulnp)"
if command -v ss >/dev/null 2>&1; then
    ss -tulnp 2>/dev/null || ss -tuln || true
else
    echo "ss command not found — install iproute2."
fi

section "4. Firewall status"
if command -v ufw >/dev/null 2>&1; then
    ufw status verbose 2>/dev/null || ufw status || true
else
    echo "ufw not installed."
fi

section "5. Disk usage (df -h)"
df -h || true

section "6. World-writable files (anyone can change them — check these)"
# -xdev keeps the search on the main disk, so it does not wander
# into /proc or mounted drives. Errors (permission denied) are hidden.
find / -xdev -type f -perm -0002 2>/dev/null | head -20 || true
echo "(showing at most 20 — run the find command yourself for the full list)"

section "7. Last failed SSH logins"
# Failed logins are recorded in the auth log on Ubuntu.
if [[ -f /var/log/auth.log ]]; then
    grep -i "Failed password" /var/log/auth.log 2>/dev/null | tail -10 || echo "No failed SSH logins found."
elif [[ -f /var/log/secure ]]; then
    grep -i "Failed password" /var/log/secure 2>/dev/null | tail -10 || echo "No failed SSH logins found."
else
    echo "No auth log found at /var/log/auth.log — nothing to report."
fi

echo ""
ok "06_audit_report.sh finished."
