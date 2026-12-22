# Lab notes

[Lab 01](lab-01-kali-wsl-opencode.md) records the Windows and WSL2 setup. The [setup guide](../SETUP.md) covers installation options.

## Add a write-up

1. Copy [the template](_TEMPLATE.md) to `lab-NN-short-name.md` and use the next available number.
2. Describe one change. State which machine you used, what you expected and how you checked the result. Test every command you include.
3. Replace private details, review the staged changes and link the new page here.

## Before publishing

Use generic hostnames and documentation addresses such as `192.0.2.10`. Leave credentials, account hashes, packet captures, keys and raw configuration files on your machine. Use placeholders in examples.

Install the [hook](../hooks/pre-commit) once per clone with `bash hooks/install-hooks.sh` from the repository root. The [scanner](../hooks/scan.sh) checks staged files for private network addresses, common credential formats and sensitive filenames. Run `sh hooks/scan.sh` to check the whole repository.

If the hook stops a commit, remove the sensitive value, stage the correction and check again. [CI](../.github/workflows/sanitize.yml) also checks pushes and pull requests. Revoke any credential that reached a remote, even if you removed it in a later commit.
