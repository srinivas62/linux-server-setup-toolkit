#!/usr/bin/env bash
# 04_firewall.sh — Configure the UFW firewall
#
# What it does, in simple words:
#   A firewall decides which network traffic may reach the server.
#   This script:
#     - Denies all incoming traffic by default (nothing gets in
#       unless we explicitly allow it).
#     - Allows outgoing traffic (the server can still reach the
#       internet for updates).
#     - Allows ports 22 (SSH), 80 (HTTP) and 443 (HTTPS).
#   With SSH_ALLOWED_IP set, port 22 is allowed ONLY from that one
#   IP address — much safer than allowing SSH from the whole internet.
#
# Usage:
#   sudo bash scripts/04_firewall.sh [--dry-run]
#   SSH_ALLOWED_IP=203.0.113.10 sudo bash scripts/04_firewall.sh
#   sudo bash scripts/04_firewall.sh --ssh-from 203.0.113.10
#
# Idempotent: ufw rules are only added if they are not already there.

set -euo pipefail

if [[ -t 1 ]]; then
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    RED='\033[0;31m'
    RESET='\033[0m'
else
    GREEN=''
    YELLOW=''
    RED=''
    RESET=''
fi

ok()   { printf '%b[OK] %s%b\n' "${GREEN}" "$*" "${RESET}"; }
skip() { printf '%b[SKIP] %s%b\n' "${YELLOW}" "$*" "${RESET}"; }
err()  { printf '%b[ERROR] %s%b\n' "${RED}" "$*" "${RESET}" >&2; }

DRY_RUN=0
SSH_ALLOWED_IP="${SSH_ALLOWED_IP:-}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=1
            echo "[DRY-RUN] No firewall rules will be changed."
            shift
            ;;
        --ssh-from)
            SSH_ALLOWED_IP="${2:-}"
            shift 2
            ;;
        *)
            err "Unknown option: $1 (use --dry-run or --ssh-from <IP>)"
            exit 1
            ;;
    esac
done

if [[ "${DRY_RUN}" -eq 0 && "$(id -u)" -ne 0 ]]; then
    err "Run this script as root, for example: sudo bash $0"
    exit 1
fi

if [[ "${DRY_RUN}" -eq 0 ]] && ! command -v ufw >/dev/null 2>&1; then
    err "ufw is not installed. Install it first: sudo apt install ufw"
    exit 1
fi

# --- Helper: add a ufw rule only if it is not already there ---
allow_rule() {
    local rule="$1"
    local label="$2"
    if [[ "${DRY_RUN}" -eq 1 ]]; then
        echo "[DRY-RUN] Would run: ufw allow ${rule}   (${label})"
        return 0
    fi
    if ufw status | grep -Fq "${rule}"; then
        skip "Rule already exists: ${label}"
    else
        ufw allow "${rule}" >/dev/null
        ok "Allowed: ${label}"
    fi
}

if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[DRY-RUN] Would run: ufw default deny incoming"
    echo "[DRY-RUN] Would run: ufw default allow outgoing"
else
    ufw default deny incoming >/dev/null
    ok "Default: deny incoming"
    ufw default allow outgoing >/dev/null
    ok "Default: allow outgoing"
fi

# --- SSH: restricted to one IP if given, otherwise open on port 22 ---
if [[ -n "${SSH_ALLOWED_IP}" ]]; then
    allow_rule "from ${SSH_ALLOWED_IP} to any port 22" "SSH (port 22) only from ${SSH_ALLOWED_IP}"
else
    allow_rule "22/tcp" "SSH (port 22)"
fi

allow_rule "80/tcp" "HTTP (port 80)"
allow_rule "443/tcp" "HTTPS (port 443)"

if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[DRY-RUN] Would run: ufw --force enable"
    ok "04_firewall.sh finished (dry-run)."
    exit 0
fi

ufw --force enable >/dev/null
ok "Firewall enabled"
ufw status verbose || true
ok "04_firewall.sh finished."
