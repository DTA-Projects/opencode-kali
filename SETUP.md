# opencode + Kali Linux

This page covers the Windows WSL2 and native Kali setups. The [Windows lab notes](homelab/lab-01-kali-wsl-opencode.md) describe the machine used for the original test.

## Installation

### 1. Windows + WSL2

One line from PowerShell. The first part needs admin (reboot once if asked):

```powershell
wsl --install -d kali-linux --no-launch; wsl -d kali-linux -u root -- bash -c '$(curl -fsSL https://raw.githubusercontent.com/DTA-Projects/opencode-kali/main/scripts/kali-opencode-install.sh)'
```

This skips the Kali setup wizard entirely: it creates a `kali` user (password `kali`, change it with `passwd`), makes it the default WSL user, and installs the toolset + opencode + the agent. If you already ran the Kali wizard and made your own user, just use the "inside any Kali" line below as that user.

### 2. Any Kali — bare metal or VM

```bash
curl -fsSL https://raw.githubusercontent.com/DTA-Projects/opencode-kali/main/scripts/kali-opencode-install.sh | sudo bash
```

For a VM: boot the Kali ISO, run the graphical installer, open a terminal, paste the line. GUI tools work out of the box in a VM; in WSL they need WSLg.

## First run

```bash
opencode auth login   # one-time model-provider auth
opencode              # open the agent picker and choose "kali"
```

**Troubleshooting**. if `opencode` isn't on your PATH yet, log out/in or run `export PATH="$HOME/.opencode/bin:$PATH"`.

## Installer options

| Env var | Effect |
|---|---|
| `OPENCODE_KALI_MINIMAL=1` | lean tool set (nmap, sqlmap, gobuster, ffuf, hydra, john, hashcat, metasploit-framework) instead of `kali-linux-headless` |
| `INSTALL_GH=1` | also install GitHub CLI (`gh` is not packaged in Kali; installed from the official .deb) |
| `KALI_USER_PASS=<pw>` | password for the auto-created WSL `kali` user (default `kali`) |

## Windows and Kali accounts

Windows and Kali keep separate OpenCode sessions. Signing in on one side does not sign you in on the other. If the installer created a user with a default password, change it before using that account.

## Lab notes

Keep raw notes private. Follow the [publication checklist](homelab/README.md) before sharing a write-up.

## Scope

Limit work to systems you own or have explicit permission to test. Review each proposed action against that scope.
