#!/usr/bin/env bash
# 05_install_stack.sh — Install the basic server tools
#
# What it does, in simple words:
#   Installs the tools this project needs, then makes sure nginx
#   (the web server) is enabled and running.
#
#   nginx     — web server, serves your website on ports 80 / 443
#   curl      — download files and test web pages from the terminal
#   htop      — a friendly, live view of CPU / memory / processes
#   net-tools — older network tools, including netstat and ifconfig
#   dnsutils  — DNS tools, including dig and nslookup
#
# Safe to run twice: a package that is already installed is skipped.
#
# Usage:
#   sudo bash scripts/05_install_stack.sh [--dry-run]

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
    echo "[DRY-RUN] No packages will be installed."
fi

if [[ "${DRY_RUN}" -eq 0 && "$(id -u)" -ne 0 ]]; then
    err "Run this script as root, for example: sudo bash $0"
    exit 1
fi

PACKAGES=(nginx curl htop net-tools dnsutils)

if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[DRY-RUN] Would run: apt-get update"
    echo "[DRY-RUN] Would install: ${PACKAGES[*]}"
    echo "[DRY-RUN] Would run: systemctl enable --now nginx"
    ok "05_install_stack.sh finished (dry-run)."
    exit 0
fi

if ! command -v apt-get >/dev/null 2>&1; then
    err "apt-get not found — this script is written for Ubuntu / Debian."
    exit 1
fi

apt-get update
ok "Package list updated"

for pkg in "${PACKAGES[@]}"; do
    # dpkg -s tells us if the package is already installed.
    if dpkg -s "${pkg}" >/dev/null 2>&1; then
        skip "Package already installed: ${pkg}"
    else
        apt-get install -y "${pkg}"
        ok "Installed: ${pkg}"
    fi
done

if command -v systemctl >/dev/null 2>&1; then
    systemctl enable --now nginx
    ok "nginx enabled and running"
    systemctl status nginx --no-pager || true
else
    skip "systemctl not found — enable nginx manually"
fi

ok "05_install_stack.sh finished."
