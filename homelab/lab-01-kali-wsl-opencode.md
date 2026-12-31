# Lab 01 — Kali + opencode on Windows/WSL2

- Date: 2026-09-21
- Status: done
- Time: ~30–45 min (mostly package downloads)

## Goal

I used a Windows desktop for this lab. These notes record what I checked inside WSL2 and which settings stayed separate from Windows. See [Setup](../SETUP.md) for the general installation guide.

## What you need

- Windows 10/11 with virtualization enabled (WSL2)
- Admin rights for the `wsl --install` step; one reboot if WSL isn't enabled yet
- An opencode model provider account (any of the providers opencode supports)
- Optional: a lab target VM or a CTF platform account to point the agent at

## Setup / changes

The original lab had five stages. These notes record the observed setup rather than recommend the original bootstrap. The current installer requires a regular user and a reviewed checkout, and no longer creates accounts, configures WSL defaults, or installs OpenCode itself. Follow the current [setup guide](../SETUP.md) for installation.

1. **Install Kali as a WSL2 distro** — `wsl --install -d kali-linux --no-launch` registers Kali without launching the first-run wizard. The old bootstrap created the user; use the normal interactive distro setup instead.
2. **Create the day-to-day `kali` user** — a normal user in the `sudo` group, set as the default WSL user in `/etc/wsl.conf`. The reference also used systemd; the current installer does not enable it. Working as `kali` + `sudo` mirrors how Kali is normally used.
3. **Install the toolset** — `kali-linux-headless` pulls the full CLI toolset (~2,000 packages: nmap, Metasploit, hashcat, john, hydra, sqlmap, gobuster, responder, impacket, ...). The current installer uses the smaller package set by default; `OPENCODE_KALI_FULL=1` opts in to the full headless set.
4. **Install opencode** — the official installer drops a self-contained binary in `~/.opencode/bin` (no Node required) and wires it into `~/.bashrc`.
5. **Install the `kali` agent** — a markdown agent file at `~/.config/opencode/agent/kali.md`, so opencode can pick it when you're doing lab work.

## Reproduce the setup

Follow [Setup](../SETUP.md) to prepare a regular user, review the current installer, verify the agent and authenticate. The original lab used a remotely downloaded script with root privileges; that historical workflow is not the recommended installation method.

## Verification

Confirmed on the reference build (2026-09-21):

| Check | Result |
|---|---|
| `nmap --version` | Nmap version 7.99 |
| `sqlmap --version` | 1.10.8 |
| `msfconsole --version`, `hashcat --version`, `john`, `hydra`, `gobuster`, `responder` | all present on PATH |
| `opencode --version` | 1.18.31 |
| Agent file | `~/.config/opencode/agent/kali.md` present |
| Distro packages | ~2,047 installed with the full headless toolset |

## What I ran into

- **GitHub CLI availability.** In the reference build, `gh` was not available from Kali's repositories. The revised installer only uses apt for optional packages; see the current setup guide if `gh` is unavailable.
- **opencode auth is per-machine and per-OS.** Windows and Kali have separate credential stores (`~/.local/share/opencode`), so authenticate once inside Kali even if Windows opencode is already set up.
- **WSL2 networking depends on configuration.** The reference used NAT. Other networking modes may differ. Verify your current lab boundaries rather than assuming WSL provides isolation.
- **The first `apt full-upgrade` is the slow part.** Kali is a rolling release; a fresh distro image can be a few hundred MB behind. Review the proposed package changes before confirming a full upgrade.
- **Keep shell scripts LF.** If you add scripts, the repo's [`.gitattributes`](../.gitattributes) pins `*.sh` to LF so hooks and installers keep working on both Windows and Linux.
- **Findings live under `~/labs/<lab-name>/`.** The agent writes per-lab notes there by default; when you want to publish a write-up, sanitize it through the scanner first (see [homelab/README.md](README.md)).

## Ideas for later

- Lab 02 (idea): stand up a target VM and wire it into the lab network
- Lab 03 (idea): CTF-platform workflow with the `kali` agent
- Lab 04 (idea): add a second Kali box (laptop) and keep the setup in sync
