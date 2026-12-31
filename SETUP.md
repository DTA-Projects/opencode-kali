# OpenCode on Kali Linux

[Back to introduction](README.md) · [Reference lab](homelab/lab-01-kali-wsl-opencode.md)

Set up OpenCode in Kali for an authorized security lab. Windows and Kali use separate settings and model-provider sessions.

## Requirements and testing status

| Environment | Status |
| --- | --- |
| Windows 10/11 with WSL2 | Tested in the [September 2026 reference lab](homelab/lab-01-kali-wsl-opencode.md); not a guarantee for every WSL version. |
| Native Kali or Kali VM | Intended installer targets; a separate clean-install test is not documented. |

You need a working Kali installation, internet access, a regular sudo-enabled user, adequate disk space for the chosen tool set, and an OpenCode model provider account. The full headless package set is approximately 2 GB in the installer description; actual disk use and downloads vary.

> [!IMPORTANT]
> Only use systems you own or have explicit permission to test. The agent's prompts do not enforce network isolation or permission boundaries. Review proposed actions; use an isolated lab where practical.

## Prepare Kali

### Windows and WSL2

If Kali is not installed, open Windows PowerShell as administrator and follow the [official WSL installation instructions](https://learn.microsoft.com/windows/wsl/install). For Kali:

```powershell
wsl --install -d kali-linux
```

Restart Windows if requested. Complete the distro's normal first-run account setup, then open Kali as your regular user. Check the distro is running with WSL2 using `wsl -l -v` in PowerShell. If Kali already works, skip installation.

### Native Kali or a virtual machine

Use the [official Kali installation documentation](https://www.kali.org/docs/installation/) to prepare your environment and create your regular user. This guide covers the OpenCode setup, not disk partitioning or installation of the operating system.

## Review the installer

The [installer](scripts/kali-opencode-install.sh) is not a read-only check. It runs with root privileges, updates package metadata, installs tools, downloads OpenCode and the Kali agent, and writes configuration. In WSL, if no default user is configured, it can create a `kali` account and change `/etc/wsl.conf`. It can replace an existing agent file. Back up any existing OpenCode configuration and review WSL settings first.

> [!WARNING]
> The current script can create an account with a predictable default password and print the password supplied for account creation. Prefer creating your own user through the normal distro setup; do not provide a real password via an environment variable to this installer. If the bootstrap creates a default-password account, change its password immediately before relying on the account. Do not publish terminal output containing credentials.

From your regular Kali shell, download the script as a file instead of piping it directly into a privileged shell. The URL points to the current main branch; review the exact file you receive.

```bash
curl -fL -o kali-opencode-install.sh https://raw.githubusercontent.com/DTA-Projects/opencode-kali/main/scripts/kali-opencode-install.sh
less kali-opencode-install.sh
```

Read the entire script and review its additional remote downloads, including the upstream OpenCode installer and agent file; reviewing the top-level script does not pin or independently verify those downloads. If a script or its changes are unacceptable, stop here.

## Install

Only after review, from the Kali shell:

```bash
sudo bash kali-opencode-install.sh
```

If you already have a working OpenCode installation, compare the agent file with your existing configuration before running the installer. This operation can affect shared OpenCode settings.

| Installer option | Effect |
| --- | --- |
| `OPENCODE_KALI_MINIMAL=1` | Selects the smaller documented tool set instead of `kali-linux-headless`. |
| `INSTALL_GH=1` | Downloads the GitHub CLI release package for amd64 if `gh` is missing. Other architectures are not covered by that branch. |
| `KALI_USER_PASS` | Legacy WSL account creation option. Avoid using a real secret here; see the password warning above. |

These are script environment variables, not OpenCode settings. If setting an optional variable, check whether your sudo configuration passes it to the script. Do not broadly preserve the environment just for installation.

## First run and verification

Open a new Kali shell as your intended regular user. If the installer changed WSL's default account, close the distro and reopen it after checking the configuration. Verify the account first.

```bash
whoami
opencode --version
```

Verify the expected agent file exists in your OpenCode configuration. The installer currently writes `~/.config/opencode/agent/kali.md`; consult the [OpenCode agent documentation](https://opencode.ai/docs/agents/) for your version if it does not appear in the picker.

Authenticate with your model provider locally and start OpenCode:

```bash
opencode auth login
opencode
```

Select the Kali agent. Confirm it opens and describes the authorized lab scope. No target scan is required to verify installation. Windows and Kali sessions are independent.

## Troubleshooting and recovery

| Symptom | What to check |
| --- | --- |
| WSL installation requests a restart | Restart Windows, complete first-run setup, then continue inside Kali. |
| Wrong account or missing agent | Check `whoami`, WSL's default user, and the agent path. Do not run the agent as root just to make it appear. |
| OpenCode is not on PATH | Open a new shell; check the installation output and PATH. |
| Provider authentication fails | Sign in inside Kali using the permitted login method. Do not copy provider credentials into public notes. |
| Packages or installer fail | Read the error, check network/disk space, and review the package state before retrying. |

The installer does not offer a full rollback. If it fails or replaces a configuration, restore the relevant backup and review package changes before removing anything. Do not reset or unregister a WSL distro as a troubleshooting shortcut.

## Next steps

Keep raw notes private. Follow the [lab publication checklist](homelab/README.md) and [reference lab notes](homelab/lab-01-kali-wsl-opencode.md) for documented observations and verification.
