#!/usr/bin/env bash
# 01_create_users.sh — Create users and groups from users.txt
#
# What it does, in simple words:
#   Reads users.txt (one line per user, like "srinivas:devops"),
#   creates the group if it does not exist yet,
#   then creates the user with a home folder and the bash shell.
#   If a user already exists, it skips that user — it never deletes
#   or overwrites an existing account. Safe to run twice.
#
# Usage:
#   sudo bash scripts/01_create_users.sh [--dry-run]
#   USERS_FILE=path/to/users.txt sudo bash scripts/01_create_users.sh
#
# Dry-run: shows what WOULD happen, changes nothing.

set -euo pipefail

# --- Colours for [OK] / [SKIP] / [ERROR] output ---
# Colours are turned off automatically when output is not a terminal
# (for example, when the output is saved to a log file).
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
    echo "[DRY-RUN] No users or groups will be created."
fi

# --- Find users.txt (next to this repo, one folder up from scripts/) ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "${SCRIPT_DIR}")"
USERS_FILE="${USERS_FILE:-${ROOT_DIR}/users.txt}"

# --- You must be root (or use sudo) to create users, unless dry-running ---
if [[ "${DRY_RUN}" -eq 0 && "$(id -u)" -ne 0 ]]; then
    err "Run this script as root, for example: sudo bash $0"
    exit 1
fi

if [[ ! -f "${USERS_FILE}" ]]; then
    err "users.txt not found at: ${USERS_FILE}"
    exit 1
fi

# Groups already planned in this dry-run, so we do not print the
# same "Would create group" line twice (users.txt lists devops twice).
SEEN_GROUPS=" "

# --- Read users.txt line by line ---
# Format per line: username:group   (blank lines and # comments are skipped)
while IFS=':' read -r username group || [[ -n "${username}" ]]; do
    # Skip blank lines and comment lines.
    [[ -z "${username}" ]] && continue
    [[ "${username}" == \#* ]] && continue

    # A group name is required on every line.
    if [[ -z "${group}" ]]; then
        err "Bad line in users.txt (expected username:group): ${username}"
        exit 1
    fi

    # 1. Create the group if it does not exist yet.
    if getent group "${group}" >/dev/null 2>&1; then
        skip "Group '${group}' already exists."
    elif [[ "${DRY_RUN}" -eq 1 && "${SEEN_GROUPS}" == *" ${group} "* ]]; then
        skip "Group '${group}' already planned in this dry-run."
    else
        if [[ "${DRY_RUN}" -eq 1 ]]; then
            echo "[DRY-RUN] Would create group: ${group}"
            SEEN_GROUPS+="${group} "
        else
            groupadd "${group}"
            ok "Created group: ${group}"
        fi
    fi

    # 2. Create the user if it does not exist yet.
    if id "${username}" >/dev/null 2>&1; then
        skip "User '${username}' already exists."
    else
        if [[ "${DRY_RUN}" -eq 1 ]]; then
            echo "[DRY-RUN] Would create user: ${username} (group ${group}, home /home/${username}, shell /bin/bash)"
        else
            # -m = create a home folder, -s = login shell, -G = extra group.
            useradd -m -s /bin/bash -G "${group}" "${username}"
            ok "Created user: ${username} (group ${group})"
        fi
    fi
done < "${USERS_FILE}"

ok "01_create_users.sh finished."
