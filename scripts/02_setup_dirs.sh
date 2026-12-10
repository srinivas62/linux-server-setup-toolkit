#!/usr/bin/env bash
# 02_setup_dirs.sh — Create the shared project folder structure
#
# What it does, in simple words:
#   Creates /opt/projects/dev, /opt/projects/staging,
#   /opt/projects/prod and /opt/projects/backups.
#   Each folder is owned by root and the "devops" group (if that
#   group exists), and gets permission 2770.
#
# Why 2770?
#   2 = setgid. New files inside the folder inherit the folder's
#       group, so the whole team can work in the same folder.
#   7 = the owner (root) can read, write and enter the folder.
#   7 = the group (devops) can read, write and enter the folder.
#   0 = everyone else gets nothing. No peeking from other users.
#
# Safe to run twice: mkdir -p and chmod do not complain if the
# folders already exist.
#
# Usage:
#   sudo bash scripts/02_setup_dirs.sh [--dry-run]
#   PROJECTS_ROOT=/tmp/test-projects bash scripts/02_setup_dirs.sh --dry-run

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
    echo "[DRY-RUN] No folders will be created or changed."
fi

# PROJECTS_ROOT lets you test in a safe folder instead of /opt/projects.
PROJECTS_ROOT="${PROJECTS_ROOT:-/opt/projects}"
GROUP_NAME="${GROUP_NAME:-devops}"

if [[ "${DRY_RUN}" -eq 0 && "$(id -u)" -ne 0 ]]; then
    err "Run this script as root, for example: sudo bash $0"
    exit 1
fi

# Check the group exists before we try to use it as the folder group.
if getent group "${GROUP_NAME}" >/dev/null 2>&1; then
    GROUP_EXISTS=1
else
    GROUP_EXISTS=0
    skip "Group '${GROUP_NAME}' does not exist yet — run 01_create_users.sh first. Folders will use group 'root' instead."
fi

for env in dev staging prod backups; do
    dir="${PROJECTS_ROOT}/${env}"

    if [[ "${DRY_RUN}" -eq 1 ]]; then
        echo "[DRY-RUN] Would create ${dir} with mode 2770"
        continue
    fi

    mkdir -p "${dir}"

    if [[ "${GROUP_EXISTS}" -eq 1 ]]; then
        chown "root:${GROUP_NAME}" "${dir}"
    else
        chown "root:root" "${dir}"
    fi

    # 2770 = setgid + owner rwx + group rwx + others none (see header).
    chmod 2770 "${dir}"
    ok "Ready: ${dir} (2770)"
done

ok "02_setup_dirs.sh finished."
