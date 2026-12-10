#!/usr/bin/env bash
# run_all.sh — Run the whole toolkit in order, and log everything
#
# What it does, in simple words:
#   Runs scripts 01 to 06 in the right order (users first, then
#   folders, then SSH hardening, firewall, software, and finally
#   the audit report), and saves all output to a timestamped log
#   file in logs/. If any step fails, it stops right there, so a
#   later step never runs on a half-finished server.
#
# Usage:
#   sudo bash scripts/run_all.sh [--dry-run]
#   sudo bash scripts/run_all.sh --dry-run --ssh-from 203.0.113.10
#
#   --dry-run   Show what WOULD happen, change nothing on the server.
#   --ssh-from  Restrict SSH (in step 04) to one IP address only.
#
# Logs: logs/run-YYYYMMDD-HHMMSS.log

set -euo pipefail

if [[ -t 1 ]]; then
    GREEN='\033[0;32m'
    RED='\033[0;31m'
    RESET='\033[0m'
else
    GREEN=''
    RED=''
    RESET=''
fi

ok()   { printf '%b[OK] %s%b\n' "${GREEN}" "$*" "${RESET}"; }
err()  { printf '%b[ERROR] %s%b\n' "${RED}" "$*" "${RESET}" >&2; }

DRY_RUN=0
SSH_FROM=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --ssh-from)
            SSH_FROM="${2:-}"
            shift 2
            ;;
        --help|-h)
            echo "Usage: sudo bash $0 [--dry-run] [--ssh-from <IP>]"
            exit 0
            ;;
        *)
            err "Unknown option: $1 (use --dry-run or --ssh-from <IP>)"
            exit 1
            ;;
    esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "${SCRIPT_DIR}")"
LOG_DIR="${ROOT_DIR}/logs"
mkdir -p "${LOG_DIR}"
LOG_FILE="${LOG_DIR}/run-$(date +%Y%m%d-%H%M%S).log"

if [[ "${DRY_RUN}" -eq 0 && "$(id -u)" -ne 0 ]]; then
    err "Run this script as root, for example: sudo bash $0"
    exit 1
fi

echo "Linux Server Setup and Hardening Toolkit"
echo "Log file: ${LOG_FILE}"
if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[DRY-RUN] Nothing will be changed on this server."
fi

# --- Run one step, log it, and stop if it fails ---
# Extra arguments for the step are passed after the script name.
run_step() {
    local script="$1"
    shift
    echo ""
    echo "--- Running: ${script} $* ---"
    # tee writes the output to the screen AND to the log file.
    # pipefail (set at the top) makes a failure inside the pipe count.
    if [[ "${DRY_RUN}" -eq 1 ]]; then
        bash "${SCRIPT_DIR}/${script}" --dry-run "$@" 2>&1 | tee -a "${LOG_FILE}"
    else
        bash "${SCRIPT_DIR}/${script}" "$@" 2>&1 | tee -a "${LOG_FILE}"
    fi
}

run_step "01_create_users.sh"
run_step "02_setup_dirs.sh"
run_step "03_harden_ssh.sh"

if [[ -n "${SSH_FROM}" ]]; then
    run_step "04_firewall.sh" --ssh-from "${SSH_FROM}"
else
    run_step "04_firewall.sh"
fi

run_step "05_install_stack.sh"
run_step "06_audit_report.sh"

echo ""
ok "run_all.sh finished. Full log: ${LOG_FILE}"
