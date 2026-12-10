# Setup & hardening notes

Short notes that go with the scripts in `scripts/`. The README is
the full guide — this file is the cheat sheet.

## Order matters

Run the steps in order: users (01) → folders (02) → SSH (03) →
firewall (04) → software (05) → audit (06). `run_all.sh` does this
for you. Folder step 02 needs the `devops` group from step 01, and
step 03 is the only step that can lock you out, so it comes after
you have a working user and before you open the firewall.

## Before step 03 (SSH hardening)

1. Create your SSH key on your laptop: `ssh-keygen -t ed25519`
2. Copy it to the server: `ssh-copy-id user@server`
3. Open a SECOND SSH session and log in with the key.
4. Only then run `03_harden_ssh.sh` — and keep that second
   session open until you have tested key login again.

## Permissions, in one table

| Mode | Owner | Group | Others | Meaning |
| --- | --- | --- | --- | --- |
| 2770 | rwx | rwx | --- | Project folders: team only, new files keep the group (setgid) |
| 700 | rwx | --- | --- | `~/.ssh` — only the user |
| 600 | rw- | --- | --- | `~/.ssh/authorized_keys` — only the user can read it |
| 755 | rwx | r-x | r-x | Normal folders / programs |

## Firewall ports

| Port | Service | Why open |
| --- | --- | --- |
| 22 | SSH | Manage the server |
| 80 | HTTP | Web traffic (nginx) |
| 443 | HTTPS | Secure web traffic (nginx) |

Everything else stays closed (default deny incoming).

## If something goes wrong

- Read the log in `logs/` — `run_all.sh` writes one per run.
- Every script is idempotent: fix the problem, run it again.
- SSH config backup: `/etc/ssh/sshd_config.bak.YYYYMMDD-HHMMSS`
- Full recovery steps, including SSH lockout, are in the README.
