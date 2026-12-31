# opencode-kali

I set up OpenCode inside Kali on WSL2. The first thing worth knowing is that Windows and Kali keep separate settings and login sessions. If OpenCode works in Windows but asks you to sign in again in Kali, that's expected.

The intended workflow is an isolated, authorized security lab. Start with the supported scope and installer review; do not grant an agent unrestricted access to systems or credentials. Install OpenCode as your regular Kali user, review the local checkout, and run the Kali installer without sudo. It never creates accounts or overwrites an existing agent. The smaller package set is installed by default; the full headless set is opt-in.

## Where to start

- [Easy VM setup (Hyper-V)](VM-SETUP.md) — start here for a prebuilt Kali VM on Windows, from download to a verified OpenCode installation.
- [Setup](SETUP.md) covers requirements, tested environments, installer side effects, first run and troubleshooting. Start there before running any script.
- [Lab 01](homelab/lab-01-kali-wsl-opencode.md) records what I tested on the original Windows machine.
- [Lab notes](homelab/README.md) explains how to turn a local write-up into a public one.

## What stays on your machine

Keep provider credentials in your local account. Leave raw logs and private notes in `~/labs/`. The public `homelab/` folder is for edited examples that someone else can follow without knowing your network layout.

Use only systems you own or have explicit permission to test. Review the scope and every proposed action yourself. Instructions in an agent file cannot enforce network boundaries.

## Security

Install the [pre-commit hook](hooks/pre-commit) once per clone with `bash hooks/install-hooks.sh`. If you already have a hooks configuration, the installer leaves it unchanged; integrate the check manually instead. Run `sh hooks/scan.sh` to check the repository and review the staged diff before publishing. [CI](.github/workflows/sanitize.yml) runs after a push, so it can flag an exposure only after the files have left your machine.

## Development checks

Run `shellcheck scripts/kali-opencode-install.sh tests/installer.sh` and `bash tests/installer.sh` to check the installer and hook setup using isolated fixtures and mocked privileged operations. No packages are installed and no accounts or system configuration are changed.

## License

Original software, including scripts, configuration, agent instructions and command templates, is licensed under [GNU GPLv3](LICENSE) (`GPL-3.0-only`).

Original documentation, including this README, guides and diagrams, is licensed under [CC BY-SA 4.0](LICENSE-DOCS). Credit [DTA-Projects](https://github.com/DTA-Projects/opencode-kali), link to the license, indicate changes and share adaptations under the same or a compatible license.

Third-party materials retain their own terms. Earlier versions distributed under the [MIT license](https://github.com/DTA-Projects/opencode-kali/blob/9dc8c92031b6be7165e9cf01780d33b8c09bfd10/LICENSE) retain those terms.
