# Linux Server Setup and Hardening Toolkit

A set of Bash scripts that turn a fresh **Ubuntu 24.04** server
(AWS EC2 or a VirtualBox VM) into a secure, organised, ready-to-use
server — step by step, with plain-language comments in every script.

I built this after finishing a Linux course covering user management,
file management, permissions, folder structure, process management,
system monitoring, basic networking, and disk / storage management.
This project uses all of those topics, and adds real DevOps and
networking skills: SSH hardening, a firewall, and a security audit.

> **Beginner-friendly:** every script explains what it does in simple
> words, at the top of the file and in the comments inside it.

## What the scripts do

| Step | Script | What it does |
| --- | --- | --- |
| 1 | `scripts/01_create_users.sh` | Creates groups and users from `users.txt` (`username:group`), with home folders and bash shell. Skips users that already exist. |
| 2 | `scripts/02_setup_dirs.sh` | Creates `/opt/projects/{dev,staging,prod,backups}` with owner `root:devops` and permission `2770` (setgid, so new files inherit the group). |
| 3 | `scripts/03_harden_ssh.sh` | Backs up `sshd_config`, disables root login and password login, checks with `sshd -t`, then restarts SSH. |
| 4 | `scripts/04_firewall.sh` | UFW: deny incoming by default, allow 22, 80, 443. Optional `--ssh-from <IP>` restricts SSH to one IP. |
| 5 | `scripts/05_install_stack.sh` | Installs and enables nginx, curl, htop, net-tools, dnsutils. |
| 6 | `scripts/06_audit_report.sh` | Read-only report: login users, sudo users, listening ports, firewall, disk usage, world-writable files, failed SSH logins. |
| All | `scripts/run_all.sh` | Runs 1–6 in order, logs to `logs/`, stops on the first error. |

## Prerequisites

- Ubuntu 24.04 (AWS EC2 or VirtualBox VM)
- An SSH key set up for your user, and a **second SSH session open**
  before you run step 3 (see Security notes)
- `sudo` access
- `bash`, `ufw`, `openssh-server` — already on a standard Ubuntu server

## How to run

```bash
git clone https://github.com/srinivas62/linux-server-setup-toolkit.git
cd linux-server-setup-toolkit
chmod +x scripts/*.sh

# 1. ALWAYS try a dry-run first — it changes nothing:
sudo bash scripts/run_all.sh --dry-run

# 2. Edit users.txt if you want different users, then run for real:
sudo bash scripts/run_all.sh

# 3. Or run one step at a time:
sudo bash scripts/01_create_users.sh
sudo bash scripts/02_setup_dirs.sh
# ... and so on

# Restrict SSH to your own IP only (recommended):
sudo bash scripts/run_all.sh --ssh-from 203.0.113.10
```

## Sample output

> **Sample output** — this is what a dry-run looks like. It was
> produced by `bash scripts/run_all.sh --dry-run` on a test machine;
> real runs will show your own users, dates, and log file name.

```
Linux Server Setup and Hardening Toolkit
Log file: logs/run-20261210-120000.log
[DRY-RUN] Nothing will be changed on this server.

--- Running: 01_create_users.sh ---
[DRY-RUN] No users or groups will be created.
[DRY-RUN] Would create group: devops
[DRY-RUN] Would create user: devops (group devops, home /home/devops, shell /bin/bash)
[SKIP] Group 'devops' already planned in this dry-run.
[DRY-RUN] Would create user: srinivas (group devops, home /home/srinivas, shell /bin/bash)
[DRY-RUN] Would create user: deploy (group deploy, home /home/deploy, shell /bin/bash)
[OK] 01_create_users.sh finished.

--- Running: 02_setup_dirs.sh ---
[DRY-RUN] No folders will be created or changed.
[SKIP] Group 'devops' does not exist yet — run 01_create_users.sh first. Folders will use group 'root' instead.
[DRY-RUN] Would create /opt/projects/dev with mode 2770
[DRY-RUN] Would create /opt/projects/staging with mode 2770
[DRY-RUN] Would create /opt/projects/prod with mode 2770
[DRY-RUN] Would create /opt/projects/backups with mode 2770
[OK] 02_setup_dirs.sh finished.

--- Running: 03_harden_ssh.sh ---
WARNING: keep a second SSH session open and confirm key login works before running this.
[DRY-RUN] Would back up /etc/ssh/sshd_config to /etc/ssh/sshd_config.bak.20261210-120000
[DRY-RUN] Would set: PermitRootLogin no
[DRY-RUN] Would set: PasswordAuthentication no
[DRY-RUN] Would set: PubkeyAuthentication yes
[DRY-RUN] Would run: sshd -t
[DRY-RUN] Would restart the ssh service
[OK] 03_harden_ssh.sh finished (dry-run).

--- Running: 04_firewall.sh ---
[DRY-RUN] Would run: ufw default deny incoming
[DRY-RUN] Would run: ufw default allow outgoing
[DRY-RUN] Would run: ufw allow 22/tcp   (SSH (port 22))
[DRY-RUN] Would run: ufw allow 80/tcp   (HTTP (port 80))
[DRY-RUN] Would run: ufw allow 443/tcp   (HTTPS (port 443))
[DRY-RUN] Would run: ufw --force enable
[OK] 04_firewall.sh finished (dry-run).

--- Running: 05_install_stack.sh ---
[DRY-RUN] Would install: nginx curl htop net-tools dnsutils
[DRY-RUN] Would run: systemctl enable --now nginx
[OK] 05_install_stack.sh finished (dry-run).

--- Running: 06_audit_report.sh ---
Linux Server Audit Report — 2026-12-10 12:00:00 UTC
...
[OK] 06_audit_report.sh finished.

[OK] run_all.sh finished. Full log: logs/run-20261210-120000.log
```

## Security notes — WHY each hardening step matters

| Step | Why it matters |
| --- | --- |
| **Back up `sshd_config` first** | If a setting breaks SSH, you can restore the working config in one copy command instead of guessing what it was. |
| **Disable root login (`PermitRootLogin no`)** | `root` is the same username on every Linux server, so attackers always try it first. No root login means that whole attack fails. |
| **Disable password login (`PasswordAuthentication no`)** | Passwords can be guessed or brute-forced — bots try thousands a day. An SSH key is a long secret file that cannot be guessed. Only keys are allowed after this step. |
| **Validate with `sshd -t` before restarting** | A typo in `sshd_config` would stop SSH from starting at all. The test catches the typo while the old, working SSH is still running. |
| **Firewall: deny incoming by default** | Everything is closed unless you explicitly open it. A service you forgot about, or installed by accident, is not reachable from the internet. |
| **Allow only 22, 80, 443** | 22 is SSH (how you manage the server), 80/443 are web traffic. Nothing else needs to be open on a basic server. |
| **Restrict SSH to one IP (`--ssh-from`)** | Even port 22 is only reachable from your own IP. Attackers elsewhere cannot even try to log in. |
| **`2770` + setgid on project folders** | Only the owner and the `devops` group can enter the folders, and new files inherit the group, so the team shares files without opening them to everyone. |
| **Audit report** | You cannot fix what you cannot see. The report shows who can log in, what is listening, and whether someone has been trying failed SSH logins. |

**Never hardcode a password or a private key in any script.**
Credentials belong in SSH keys and, for other tools, in environment
variables or a vault — never in a file you commit to GitHub.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| `Permission denied` when running a script | Run it with `sudo`, e.g. `sudo bash scripts/01_create_users.sh`. Only step 6 works without root. |
| `users.txt not found` | Run from the repo root, or set `USERS_FILE=/path/to/users.txt`. |
| `ufw is not installed` | `sudo apt install ufw`, then run step 4 again. |
| `sshd -t failed` | Step 3 restores the backup automatically. Check the error, fix the setting, and run it again. |
| nginx is not running after step 5 | `sudo systemctl status nginx`, then `sudo systemctl restart nginx`, then `sudo journalctl -u nginx -n 50`. |
| A script stops halfway | `run_all.sh` stops on the first error on purpose. Read the log in `logs/`, fix the problem, and run it again — every step is safe to run twice. |

### Recovering from an SSH lockout

This is the scary one, so read it **before** you run step 3:

1. **Prevention is the fix.** Keep a second SSH session open, and
   confirm key login works in it, before you run step 3.
2. If you are locked out of an **AWS EC2** instance: stop the
   instance, detach its root volume, attach it to a second (rescue)
   instance, mount it, and edit
   `/etc/ssh/sshd_config` on that volume to set
   `PasswordAuthentication yes` (temporarily), or copy the backup
   `sshd_config.bak.*` over `sshd_config`. Then re-attach the volume
   and start the instance.
3. If it is a **VirtualBox VM**: use the VM console in VirtualBox
   (not SSH), log in directly, and restore the backup:
   `sudo cp /etc/ssh/sshd_config.bak.* /etc/ssh/sshd_config`
   then `sudo systemctl restart ssh`.
4. If it is a **cloud console**: most providers have a serial console
   or web console — use it the same way as the VirtualBox console.
5. Once you are back in, fix your SSH key (usually the key was never
   copied to `~/.ssh/authorized_keys`, or its permissions were wrong:
   `~/.ssh` must be `700`, `authorized_keys` must be `600`), test
   key login again, and only then re-run step 3.

## Test checklist

- [ ] `bash -n scripts/*.sh` — no syntax errors
- [ ] `shellcheck scripts/*.sh` — no warnings (see Verification below)
- [ ] `bash scripts/run_all.sh --dry-run` — shows planned actions, changes nothing
- [ ] Run on a fresh Ubuntu 24.04 VM, then run `run_all.sh` a second time — every step should say `[SKIP]` or `[OK]`, not fail
- [ ] `sudo bash scripts/06_audit_report.sh` — report prints, no errors
- [ ] SSH with your key after step 3, from your second session
- [ ] `sudo ufw status verbose` — shows deny incoming, allow 22/80/443
- [ ] `curl http://localhost` — nginx welcome page

## What I learned

- **Bash safety habits:** `set -euo pipefail`, quoting every
  variable, and checking for root before doing anything dangerous.
- **Idempotency:** a good setup script can run twice without breaking
  anything — check first (`id`, `getent`, `dpkg -s`), then act.
- **SSH hardening, and why:** root login and password login are the
  two biggest doors attackers knock on, and a backup + `sshd -t`
  is what keeps a hardening change from locking me out.
- **Permissions that mean something:** `2770` and setgid are not
  magic numbers — 2 keeps the group, 7/7/0 decides who can enter.
- **Firewalls are allow-lists, not block-lists:** deny everything,
  then open only the three ports this server needs.
- **Auditing:** a server is not "done" when it is set up — the audit
  report is how you keep checking it afterwards.

## Verification (how this project was tested)

- `bash -n` on every script — **7/7 pass**.
- **ShellCheck 0.10.0** (standalone binary downloaded to `/tmp`,
  no system install) at warning level — **pass, exit 0**.
  Four unused-variable warnings were found and fixed first.
- `bash scripts/run_all.sh --dry-run` — **pass, exit 0**; the
  output above is the real dry-run output, with only the timestamp
  and log-file name changed.
- Safe functional tests on the build machine (no system changes):
  step 02 run for real in `/tmp/test-projects` — folders created
  with mode `2770` and setgid, second run idempotent, exit 0;
  step 03 run against a temp copy of `sshd_config` — backup made,
  commented defaults replaced (not duplicated), second run
  idempotent. It exits 1 on this build VM only because there is no
  SSH service to restart here; on a real Ubuntu server the restart
  step is what makes it exit 0.
- Steps 01, 04 and 05 were **not** run for real on the build VM —
  they create users, change the firewall, and install packages.
  They were verified by `bash -n`, ShellCheck, and dry-run only.
  Run them for real on your own Ubuntu 24.04 VM first, with
  `--dry-run` first.

## License

MIT — see [LICENSE](LICENSE).
