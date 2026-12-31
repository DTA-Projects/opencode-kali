# Kali VM Setup (Hyper-V)

[Back to introduction](README.md) · [Full setup and troubleshooting](SETUP.md)

This guide walks through setting up the official prebuilt Kali Linux VM on Windows with Hyper-V, then installing OpenCode and the stable opencode-kali release. No manual Kali OS installation is required.

> [!IMPORTANT]
> Work through these steps in order. This is a VM for authorized security labs, not an environment for testing arbitrary networks. A VM and an AI agent's instructions do not enforce authorization or network isolation.

## Before starting

The reference setup was tested with Kali Rolling 2026.4 (x86-64), the official Hyper-V VM, OpenCode 2.7.0 and [opencode-kali v1.0.0](https://github.com/DTA-Projects/opencode-kali/releases/tag/v1.0.0). The prebuilt image already included the selected Kali tools; the installer upgraded them and added the agent. Other Kali images and OpenCode versions may differ.

| Requirement | Recommendation |
| --- | --- |
| Host | Windows 11 Pro or Enterprise on an x64 PC with hardware virtualization enabled |
| Memory | 16 GB host RAM recommended; start with 4 GB for the guest, or 8 GB if the host can spare it |
| CPU | Start with 2–4 virtual processors, leaving resources for Windows |
| Storage | Prefer an SSD with roughly 80–100 GB free for the downloaded image, extracted disk, updates and checkpoints |
| Access | Windows administrator rights for Hyper-V setup, internet access for downloads and an OpenCode provider account |

These resource values are starting recommendations, not measured requirements or the exact resources used in the reference test. Windows Home does not provide the full Hyper-V role. See [Microsoft's hardware requirements](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/host-hardware-requirements) before proceeding.

## 1. Enable Hyper-V (Windows)

If Hyper-V Manager already works, skip this step.

1. Open Start and search for **Turn Windows features on or off**.
2. Enable **Hyper-V**, including its management tools and platform.
3. Confirm and restart Windows when prompted.
4. Open **Hyper-V Manager** from Start.

If Hyper-V is unavailable, check the Windows edition and hardware virtualization settings. See the [official Hyper-V installation guide](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/get-started/Install-Hyper-V). Do not use unofficial Windows Home workarounds.

## 2. Download and verify Kali (Windows)

1. Open [Get Kali](https://www.kali.org/get-kali/).
2. Under prebuilt virtual machines, choose the **Hyper-V amd64** image, not an installer ISO or an image for another hypervisor. Download the archive using Kali's official link.
3. Follow [Kali's secure image verification guide](https://www.kali.org/docs/introduction/download-images-securely/) to obtain the matching signed checksum file and verify its signature against Kali's official signing key.
4. Open PowerShell in the download folder and compute the archive's SHA-256 hash (substitute the actual archive filename):

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath ".\kali-linux-2026.4-hyperv-amd64.7z"
```

Compare the complete hash against the entry for that exact file in the verified checksum list. If the signature or hash does not match, stop and obtain a legitimate copy. Do not use an unverified archive.

## 3. Import the VM (Windows)

1. Extract the verified archive using [7-Zip](https://www.7-zip.org/) into a dedicated folder on the drive where you want the VM to live. Do not run files directly from the archive.
2. Open the extracted folder. Review the included `install-vm.bat` file with a text editor, then run it and approve the Windows administrator prompt only if it is the verified Kali package's expected import script.
3. Open Hyper-V Manager and locate the newly created Kali VM. Before starting it, open its **Settings** and review memory, processor count, disk location and network adapter.
4. For the first boot, set the network adapter to **Not connected**. Start the VM, then use **Connect** to open its console.

See [Kali's official Hyper-V import guide](https://www.kali.org/docs/virtualization/import-premade-hyperv/) for the current archive layout and console connection options. The virtual disk is registered in place; do not move or delete the extracted VM files afterward.

## 4. Prepare Kali (inside the VM)

Log in using the regular `kali` account and the [documented initial credentials for prebuilt images](https://www.kali.org/docs/introduction/default-credentials/). Immediately open a terminal and change the initial password interactively:

```bash
passwd
```

Do not reuse a personal password, enter it into an AI chat, or place it in a command or configuration file. Keep the VM disconnected from the network until the initial password is changed. Shut down the guest normally, then reconnect it through its Hyper-V network adapter using the **Default Switch** if available (or an approved NAT network) for downloads. Avoid an external/bridged switch or port forwarding for this guide.

Start Kali again and run:

```bash
cat /etc/os-release
whoami
uname -m
df -h /
command -v git
command -v curl
```

Check that the distribution is Kali, the account is not root, the architecture is `x86_64`, and there is adequate free disk space. Git and curl should show executable paths. If either is missing, install it from your trusted Kali apt repositories after reviewing the package prompt:

```bash
sudo apt update
sudo apt install git curl
```

If a command paste includes stray `^[[200~` characters or a trailing tilde, cancel the command with Ctrl+C and type it manually. The Hyper-V console's clipboard typing feature may be available, and Kali's enhanced session can support clipboard sharing; use the console rather than enabling SSH just to paste commands.

### Checkpoint: before OpenCode

Shut Kali down normally. In Hyper-V Manager, right-click the VM, choose **Checkpoint**, and name the checkpoint `Pre-OpenCode-Install` in the Checkpoints pane. Start the VM again. Refer to [Microsoft's checkpoint guide](https://learn.microsoft.com/en-us/virtualization/hyper-v-on-windows/user-guide/checkpoints) if the checkpoint option is unavailable.

## 5. Install OpenCode (inside Kali)

Use the [official OpenCode CLI installation guide](https://opencode.ai/docs/). Install as the regular Kali user, not with sudo.

For the upstream v2 installer, download the script to a temporary file instead of piping it into Bash:

```bash
installer="$(mktemp)"
curl -fsSL --proto "=https" --proto-redir "=https" https://opencode.ai/v2/install -o "$installer" && less "$installer"
```

If the download fails, stop. Review the script, including what it downloads and changes; verify upstream checksums or signatures when available. Press `q` to exit the viewer. If it is acceptable and the download succeeded, run it:

```bash
bash "$installer"
rm -f -- "$installer"
```

Alternatively, choose the appropriate Linux x64 standalone CLI download from the official instructions and follow its installation guidance. Open a new terminal to pick up any PATH changes:

```bash
opencode --version
```

The reference used OpenCode 2.7.0; this upstream installation method may install a different current version. If OpenCode is not found, resolve that before continuing. Do not sign in to the model provider yet.

## 6. Install opencode-kali (inside Kali)

Use the stable release instead of a moving development branch. From your home directory:

```bash
cd ~
git clone --branch v1.0.0 --single-branch https://github.com/DTA-Projects/opencode-kali.git
cd opencode-kali
git rev-parse HEAD
```

For v1.0.0, the expected commit is `d05f960bda781e79986c15c039ffd47cce6cd530`. A detached HEAD is normal when checking out a release tag. If the commit differs, stop and check the release on GitHub.

Read both bundled files before running anything:

```bash
less scripts/kali-opencode-install.sh
less agent/kali.md
```

The installer updates apt metadata, installs the smaller package set by default, and adds a user-owned agent file without replacing existing agents. Review any existing OpenCode configuration for conflicts. Run the regression tests first (they use mocked privileged operations):

```bash
bash tests/installer.sh
```

Continue only when all 24 regression-test groups pass.

```bash
bash scripts/kali-opencode-install.sh
```

**Do not run this command with sudo.** Apt will request your password through sudo if necessary. Review and confirm the proposed package changes. If installation fails, stop and see [Troubleshooting and recovery](SETUP.md#troubleshooting-and-recovery).

## 7. Verify the installation

For a fresh profile using the default configuration path:

```bash
stat -c '%U:%G %a %n' ~/.config/opencode/agents/kali.md
cmp agent/kali.md ~/.config/opencode/agents/kali.md
```

The agent should be owned by your regular user with mode `600`; `cmp` should return silently when the files match. An already customized agent is intentionally preserved instead. See [configuration and reruns](SETUP.md#configuration-and-reruns) if your paths differ.

Optionally verify rerun behavior: record the checksum with `sha256sum ~/.config/opencode/agents/kali.md`, run the installer again, then repeat the checksum. The file should be unchanged and the installer should report that the existing agent was preserved. Apt may still offer package updates if the repository has changed.

### Checkpoint: installed baseline

Before connecting any provider account, shut down the VM and create a checkpoint named `OpenCode-Baseline` using Hyper-V Manager. A checkpoint is not a backup; it captures VM state, may grow over time, and restoring it discards later changes. Keep checkpoints private, particularly if created after login or credential entry. Do not export or share guest disks containing credentials.

Restart the VM and connect a provider using the normal OpenCode flow:

```bash
opencode auth login
opencode
```

Follow the prompts locally and select the Kali agent. If it appears in the agent selector, the installation check is complete. No scan or exploitation is required.

## 8. Keep the lab isolated

- Use the NAT connection only as needed for trusted downloads, updates and the model provider.
- For local lab VMs, use a dedicated **Private** virtual switch, and disconnect Internet-facing adapters when they are not needed. See [Microsoft's virtual switch guide](https://learn.microsoft.com/en-us/virtualization/hyper-v-on-windows/quick-start/connect-to-network). NAT is not a strict security boundary or permission to test other devices.
- If an exercise needs Internet access for the provider, use an explicitly authorized lab network with appropriate egress restrictions. Do not bridge deliberately vulnerable targets to a household, school or work LAN.
- Keep provider keys and raw lab notes private. Do not grant automatic approval to unrestricted agent commands or mount host personal folders in the guest.
- Use only systems you own or have explicit permission to test. Review proposed commands and scope before running them.
- To recover from a problematic change, back up anything you need first, shut down the VM and use Hyper-V Manager to apply a known-good checkpoint. Applying an old checkpoint can discard work created since it was taken.

For installer options, migration and recovery, continue to the [full setup guide](SETUP.md). See [lab notes](homelab/README.md) before publishing observations.
