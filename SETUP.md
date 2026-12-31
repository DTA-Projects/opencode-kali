# OpenCode on Kali Linux

[Back to introduction](README.md) · [Easy VM setup (Hyper-V)](VM-SETUP.md) · [Reference lab](homelab/lab-01-kali-wsl-opencode.md)

Set up OpenCode in Kali for an authorized security lab. Windows and Kali use separate settings and model-provider sessions.

## Requirements

- Kali Linux on WSL2, bare metal or a VM.
- A regular Kali user with sudo access and a working internet connection.
- Git, adequate disk space for the selected tool packages, and an installed OpenCode client.
- An OpenCode model-provider account for first run.

### Tested environments

| Environment | Verification |
| --- | --- |
| Kali Rolling 2026.4 (x86-64), official Hyper-V VM, OpenCode 2.7.0 | All 24 regression-test groups, default package setup, agent ownership and mode `600`, unchanged agent checksum on rerun, and agent recognition in OpenCode passed. |
| WSL2 | The [September 2026 reference lab](homelab/lab-01-kali-wsl-opencode.md) tested an earlier installer; the revised installer has not been verified on WSL2. |
| Bare metal or minimal Kali installation | Intended targets; live installation not yet verified. |

The Hyper-V VM already contained the selected tool packages. The first run upgraded packages and installed the agent; the second run reported no package changes and preserved the agent. This verifies setup on the official preconfigured image, not package installation from a minimal Kali system. The full headless option was checked with mocked package operations only. No target scan was needed for acceptance.

> [!IMPORTANT]
> Only use systems you own or have explicit permission to test. Agent instructions do not enforce network isolation or permission boundaries. Review proposed actions and use an isolated lab where practical.

## Prepare Kali

### Windows and WSL2

If Kali is not installed, open Windows PowerShell as administrator and follow the [official WSL installation instructions](https://learn.microsoft.com/windows/wsl/install). For Kali:

```powershell
wsl --install -d kali-linux
```

Restart Windows if requested. Complete Kali's normal first-run account setup interactively, choosing your own password, then open Kali as your regular user. Check the distro is running with WSL2 using `wsl -l -v` in PowerShell.

If Kali already works, skip installation. The OpenCode installer does not create users, set passwords, grant sudo access or modify `/etc/wsl.conf`. If you started in a root shell, switch to your intended regular account before proceeding.

### Native Kali or a virtual machine

For a Windows host with Hyper-V, follow the [easy VM setup guide](VM-SETUP.md) from the official prebuilt image through the verified stable release. For other environments, use the [official Kali installation documentation](https://www.kali.org/docs/installation/) to prepare a regular user. This guide does not cover disk partitioning or operating system installation.

## Install OpenCode

Follow the [official OpenCode installation documentation](https://opencode.ai/docs/) to install OpenCode as your regular Kali user. Review the selected installation method, verify downloaded releases against trusted upstream checksums or signatures when available, and avoid executing unreviewed remote shell scripts. Do not install OpenCode using sudo.

Open a new shell and verify:

```bash
whoami
opencode --version
```

Stop if the account is root or OpenCode is unavailable. The repository installer does not download or execute the upstream OpenCode installer.

## Review this repository

The installer uses the agent file from the same local checkout. It updates apt metadata, installs the selected Kali packages, and adds a user-owned agent file only if one is absent. It does not replace existing OpenCode settings, change WSL defaults, or download a mutable agent or GitHub CLI release package.

If Git is missing, install it using Kali's configured package repositories.

From your regular Kali shell:

```bash
git clone https://github.com/DTA-Projects/opencode-kali.git
cd opencode-kali
git rev-parse HEAD
less scripts/kali-opencode-install.sh
less agent/kali.md
```

Record the commit if you need to reproduce the exact setup. Review both files and your configured apt repositories; stop if any changes or package sources are unacceptable. Review existing OpenCode configuration for a conflicting agent named `kali` before proceeding (including global and project configuration). Back up settings that you intend to edit manually.

## Install

Run from your regular Kali shell in the reviewed checkout:

```bash
bash scripts/kali-opencode-install.sh
```

Do not prefix this command with sudo. Only the apt operations request sudo. Review apt's proposed package changes before confirming. Keep the terminal available for sudo and apt prompts.

| Installer option | Effect |
| --- | --- |
| No options (or `OPENCODE_KALI_FULL=0`) | Installs the existing smaller package set. Download size and disk use still vary. |
| `OPENCODE_KALI_FULL=1` | Opts in to the full `kali-linux-headless` package set. |
| `INSTALL_GH=1` | Includes GitHub CLI (`gh`) from configured apt repositories. If unavailable, installation fails rather than downloading an unverified package. |

For the full toolset, opt in explicitly:

```bash
OPENCODE_KALI_FULL=1 bash scripts/kali-opencode-install.sh
```

The deprecated `OPENCODE_KALI_MINIMAL` variable still works when supplied: `1` selects minimal; `0` or an empty value selects full, matching the old behavior. It prints a migration warning. Remove it to use the new minimal default, or migrate to `OPENCODE_KALI_FULL=0`/`1`. Do not supply both variables. Existing packages are not uninstalled when selecting minimal.

If GitHub CLI is not available from your configured repositories, leave `INSTALL_GH` unset and use the [official GitHub CLI installation instructions](https://github.com/cli/cli/blob/trunk/docs/install_linux.md) separately, reviewing and verifying the chosen package source.

### Configuration and reruns

A new agent is placed at `~/.config/opencode/agents/kali.md`, or under `$XDG_CONFIG_HOME/opencode/agents/` when an absolute XDG config directory is set. The installer creates missing directories and the agent with restrictive permissions. Existing `agents/kali.md` and legacy `agent/kali.md` files are left unchanged, even when they differ from this checkout. Rerun the installer to retry package setup; it will not update an installed agent.

If an agent already exists, compare it with the checkout and merge changes manually after backing it up. A symlinked or invalid configuration path, or a custom `OPENCODE_CONFIG_DIR`, requires manual setup; the installer refuses to write through those paths. See the [OpenCode agent documentation](https://opencode.ai/docs/agents/) for settings specific to your installed version.

## First run and verification

From your intended regular Kali user:

```bash
whoami
opencode --version
opencode auth login
opencode
```

Select the Kali agent and confirm it describes the authorized lab scope. No target scan is required to verify installation. Windows and Kali sessions are independent.

If OpenCode does not find the agent, confirm the file is in the configuration directory used by your version and check for conflicting definitions. Do not run the agent as root just to make it appear.

## Troubleshooting and recovery

| Symptom | What to check |
| --- | --- |
| WSL installation requests a restart | Restart Windows, complete first-run setup, then continue inside Kali. |
| Installer refuses root/sudo | Open your regular Kali user's shell and run the script without sudo. |
| OpenCode is not available | Install it separately and open a new shell; check PATH. |
| Existing agent or config path is preserved | Review the existing file or dotfile links and merge the bundled agent manually. |
| Permission denied on a previous installation | Inspect the affected configuration directory and file ownership. Correct only the intended user-owned paths, after a backup. Do not run the installer as root. |
| Provider authentication fails | Sign in inside Kali using the permitted login method. Do not copy provider credentials into public notes. |
| Package setup fails | Check apt's output, network, repository availability and disk space. Review the package state before retrying. |

The installer stops on package failure before adding the agent. It does not offer a full package rollback: apt may have partially applied changes before reporting an error. No existing agent is overwritten. Do not reset or unregister a WSL distro as a troubleshooting shortcut.

### Upgrading from the old installer

Earlier versions could create a WSL user with a predictable password, print the supplied password, append a WSL default-user setting and write an agent as root. The old password environment variable is now rejected.

- If you used that bootstrap, change the affected account password interactively with `passwd` while signed in as that account. Rotate it anywhere else it was reused and review any terminal logs or shell history that may contain it.
- Back up and review `/etc/wsl.conf` if a previous run changed the default user. Keep one valid user section and preserve unrelated settings; follow [Microsoft's WSL configuration guidance](https://learn.microsoft.com/windows/wsl/wsl-config).
- Review existing OpenCode agent files and their ownership before any manual update. The revised installer does not remove old files, repair previous account changes or reset passwords.

## Next steps

Keep raw notes private. Follow the [lab publication checklist](homelab/README.md) and [reference lab notes](homelab/lab-01-kali-wsl-opencode.md) for documented observations and verification.
