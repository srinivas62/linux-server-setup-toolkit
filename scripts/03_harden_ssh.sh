#!/usr/bin/env bash
# 03_harden_ssh.sh — Harden the SSH server configuration
#
# What it does, in simple words:
#   1. Makes a backup copy of /etc/ssh/sshd_config first.
#   2. Turns off root login over SSH.
#   3. Turns off password login — only SSH keys are allowed.
#   4. Checks the new config with `sshd -t` (a syntax test).
#   5. Restarts SSH only if that test passes.
#
# !!! WARNING — read this before you run it !!!
#   - Keep a SECOND SSH session open to this server while you run it.
#   - First, confirm you can log in with your SSH key in that second
#     session. If key login does not work yet, do NOT run this script
#     — you could lock yourself out (see README troubleshooting).
#   - This script never deletes the backup, so you can restore it.
#
# Usage:
#   sudo bash scripts/03_harden_ssh.sh [--dry-run]
#   SSHD_CONFIG=/tmp/test-sshd_config bash scripts/03_harden_ssh.sh --dry-run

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
if [[ "${1:-}" == "--dry-run" ]]; then
    DRY_RUN=1
    echo "[DRY-RUN] No SSH settings will be changed."
fi

SSHD_CONFIG="${SSHD_CONFIG:-/etc/ssh/sshd_config}"

if [[ "${DRY_RUN}" -eq 0 && "$(id -u)" -ne 0 ]]; then
    err "Run this script as root, for example: sudo bash $0"
    exit 1
fi

# Dry-run must not need the real sshd_config to exist — it only
# shows what WOULD happen, so print the plan and stop here.
if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "WARNING: keep a second SSH session open and confirm key login works before running this."
    echo "[DRY-RUN] Would back up ${SSHD_CONFIG} to ${SSHD_CONFIG}.bak.$(date +%Y%m%d-%H%M%S)"
    echo "[DRY-RUN] Would set: PermitRootLogin no"
    echo "[DRY-RUN] Would set: PasswordAuthentication no"
    echo "[DRY-RUN] Would set: PubkeyAuthentication yes"
    echo "[DRY-RUN] Would run: sshd -t"
    echo "[DRY-RUN] Would restart the ssh service"
    ok "03_harden_ssh.sh finished (dry-run)."
    exit 0
fi

if [[ ! -f "${SSHD_CONFIG}" ]]; then
    err "sshd_config not found at: ${SSHD_CONFIG}"
    exit 1
fi

echo "WARNING: keep a second SSH session open and confirm key login works before running this."

# --- Helper: set one setting in sshd_config, or add it if missing ---
# Idempotent: running it twice changes nothing the second time.
set_setting() {
    local key="$1"
    local value="$2"
    if grep -Eq "^[[:space:]]*#?[[:space:]]*${key}[[:space:]]+" "${SSHD_CONFIG}"; then
        # Setting exists (maybe commented out or with a different value) — replace the line.
        sed -i "s|^[[:space:]]*#*[[:space:]]*${key}[[:space:]]*.*|${key} ${value}|" "${SSHD_CONFIG}"
    else
        echo "${key} ${value}" >> "${SSHD_CONFIG}"
    fi
}

# --- 1. Back up the config first, with a timestamp in the name ---
BACKUP="${SSHD_CONFIG}.bak.$(date +%Y%m%d-%H%M%S)"

cp "${SSHD_CONFIG}" "${BACKUP}"
ok "Backed up ${SSHD_CONFIG} to ${BACKUP}"

# --- 2. Apply the hardening settings ---
set_setting "PermitRootLogin" "no"
ok "PermitRootLogin no (root cannot log in over SSH)"

set_setting "PasswordAuthentication" "no"
ok "PasswordAuthentication no (only SSH keys work)"

set_setting "PubkeyAuthentication" "yes"
ok "PubkeyAuthentication yes"

# --- 3. Test the config BEFORE restarting, so a typo cannot break SSH ---
if command -v sshd >/dev/null 2>&1; then
    if sshd -t; then
        ok "sshd -t passed — config is valid"
    else
        err "sshd -t failed — restoring the backup"
        cp "${BACKUP}" "${SSHD_CONFIG}"
        exit 1
    fi
else
    skip "sshd command not found — skipping sshd -t check"
fi

# --- 4. Restart SSH so the new settings take effect ---
if command -v systemctl >/dev/null 2>&1; then
    # The service is called "ssh" on Ubuntu and "sshd" on some other distros.
    if systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null; then
        ok "SSH service restarted"
    else
        err "Could not restart the SSH service — check it manually, backup is at ${BACKUP}"
        exit 1
    fi
else
    skip "systemctl not found — restart SSH manually"
fi

ok "03_harden_ssh.sh finished. Test key login in your second session now."
