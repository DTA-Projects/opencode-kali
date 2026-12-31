#!/usr/bin/env bash
# Install Kali packages and the bundled OpenCode agent from a reviewed checkout.
# Run as your regular Kali user after installing OpenCode separately:
#   bash scripts/kali-opencode-install.sh
#
# Optional environment variables:
#   OPENCODE_KALI_FULL=1     Opt in to the full Kali headless package set.
#   OPENCODE_KALI_MINIMAL    Deprecated; see SETUP.md for migration.
#   INSTALL_GH=1            Include gh from configured apt repositories.
set -euo pipefail

# A script piped to bash has no checkout or bundled agent to review.
if [[ -z "${BASH_SOURCE[0]:-}" ]]; then
  printf 'Error: run this script from a reviewed repository checkout, not stdin.\n' >&2
  exit 1
fi

die() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

require_regular_user() {
  [[ "$1" != 0 ]] || die "Run this script as your regular Kali user, not root or sudo."
}

is_kali() {
  grep -Eq '^ID=(kali|"kali")$' /etc/os-release
}

has_opencode() {
  command -v opencode >/dev/null 2>&1 ||
    [[ -f "$HOME/.opencode/bin/opencode" && -x "$HOME/.opencode/bin/opencode" ]]
}

run_as_root() {
  /usr/bin/sudo -- "$@"
}

install_packages() {
  local -a packages=(git curl nmap sqlmap gobuster ffuf hydra john hashcat metasploit-framework)
  if [[ "$1" == 1 ]]; then
    packages=(kali-linux-headless git curl)
  fi
  if [[ "${INSTALL_GH:-0}" == 1 ]]; then
    packages+=(gh)
  fi

  printf '==> Updating package metadata\n'
  run_as_root /usr/bin/apt-get -o APT::Update::Error-Mode=any update ||
    die "Package metadata update failed; no package installation or agent setup was attempted."
  printf '==> Installing packages through apt (review the confirmation prompt)\n'
  run_as_root /usr/bin/apt-get install "${packages[@]}" ||
    die "Package installation failed; review apt's output and package state before retrying. The agent was not installed."
}

# Reject symlinked directories and non-directory path components rather than
# writing through them. This also catches dangling symlinks.
validate_directory_chain() {
  local rest="${1#/}" component current=""
  while [[ -n "$rest" ]]; do
    component="${rest%%/*}"
    current+="/$component"
    [[ ! -L "$current" ]] || die "Symlinked configuration directory: $current. Install the agent manually."
    [[ ! -e "$current" || -d "$current" ]] ||
      die "Configuration path is not a directory: $current"
    [[ "$rest" == */* ]] || break
    rest="${rest#*/}"
  done
}

validate_config() {
  local config_dir="$1" path parent
  validate_directory_chain "$config_dir/agents"
  validate_directory_chain "$config_dir/agent"

  for path in "$config_dir/agents/kali.md" "$config_dir/agent/kali.md"; do
    [[ ! -L "$path" && ( ! -e "$path" || -f "$path" ) ]] ||
      die "The agent path is a symlink or is not a regular file: $path. Nothing was overwritten."
  done

  # An existing agent is never replaced, including legacy singular directories.
  if [[ ! -f "$config_dir/agents/kali.md" && ! -f "$config_dir/agent/kali.md" ]]; then
    parent="$config_dir/agents"
    while [[ ! -d "$parent" ]]; do
      parent="$(dirname -- "$parent")"
    done
    [[ -O "$parent" && -w "$parent" && -x "$parent" ]] ||
      die "Cannot safely create an agent in $parent as the current user. Check ownership and permissions."
  fi
}

# Work entirely as the invoking user. Publish a complete file with a hard
# link that fails if the destination exists, including on a concurrent rerun.
install_agent() (
  local source="$1" config_dir="$2" destination="$2/agents/kali.md"
  local path found=0 temp=""
  validate_config "$config_dir"

  for path in "$destination" "$config_dir/agent/kali.md"; do
    if [[ -f "$path" ]]; then
      printf '==> Existing agent preserved: %s (review manually before updating)\n' "$path"
      found=1
    fi
  done
  if (( found )); then
    return 0
  fi

  umask 077
  mkdir -p -- "$config_dir/agents"
  validate_config "$config_dir"
  trap 'if [[ -n "$temp" ]]; then rm -f -- "$temp"; fi' EXIT
  temp="$(mktemp -- "$config_dir/agents/.kali.md.XXXXXXXX")"
  cat -- "$source" > "$temp"
  ln -T -- "$temp" "$destination" ||
    die "Could not publish $destination without replacing an existing path. Review the directory and retry."
  printf '==> Installed agent: %s\n' "$destination"
)

main() {
  require_regular_user "$EUID"
  (( $# == 0 )) || die "Unexpected arguments. See SETUP.md for supported options."
  # Never read or print the legacy password variable, even if it was supplied.
  [[ ! -v KALI_USER_PASS ]] ||
    die "KALI_USER_PASS is no longer supported. Create and configure your regular user through Kali."
  local full="${OPENCODE_KALI_FULL-0}"
  case "$full" in 0|1) ;; *) die "OPENCODE_KALI_FULL must be 0 or 1." ;; esac
  if [[ -v OPENCODE_KALI_MINIMAL ]]; then
    [[ ! -v OPENCODE_KALI_FULL ]] ||
      die "Set only OPENCODE_KALI_FULL; do not combine it with OPENCODE_KALI_MINIMAL."
    # Preserve explicitly supplied legacy values, including the old empty-value default.
    case "${OPENCODE_KALI_MINIMAL:-0}" in
      0) full=1 ;;
      1) full=0 ;;
      *) die "OPENCODE_KALI_MINIMAL must be 0 or 1." ;;
    esac
    printf 'Warning: OPENCODE_KALI_MINIMAL is deprecated; use OPENCODE_KALI_FULL=%s instead.\n' "$full" >&2
  fi
  case "${INSTALL_GH:-0}" in 0|1) ;; *) die "INSTALL_GH must be 0 or 1." ;; esac
  is_kali || die "This installer supports Kali Linux only."
  [[ -n "${HOME:-}" && "$HOME" == /* && -d "$HOME" ]] ||
    die "A valid absolute HOME directory is required."
  [[ -z "${OPENCODE_CONFIG_DIR:-}" ]] ||
    die "Custom OPENCODE_CONFIG_DIR is set. Review and install the agent manually."

  # Resolve the bundled agent relative to this script, never the current
  # working directory or a moving remote branch.
  [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]] ||
    die "Run the script from a reviewed repository checkout, not from stdin."
  local root source config_home config_dir
  root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
  source="$root/agent/kali.md"
  [[ -f "$source" && ! -L "$source" && -r "$source" && -s "$source" ]] ||
    die "Bundled agent is missing or invalid. Use a complete reviewed checkout."
  config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  [[ "$config_home" == /* ]] || die "XDG_CONFIG_HOME must be an absolute path."
  [[ "$config_home/" != *"/../"* && "$config_home/" != *"/./"* ]] ||
    die "XDG_CONFIG_HOME must not contain . or .. path components."
  config_dir="$(realpath -ms -- "$config_home/opencode")"
  validate_config "$config_dir"
  has_opencode ||
    die "Install OpenCode separately as your regular user, then rerun this script (see SETUP.md)."

  install_packages "$full"
  install_agent "$source" "$config_dir"

  printf '\nSetup complete. Verify OpenCode and review the agent before using it.\n'
  printf '  opencode --version\n  opencode auth login\n  opencode\n'
}

# Allow the regression tests to source the functions without performing setup.
if [[ "${BASH_SOURCE[0]:-}" == "$0" ]]; then
  main "$@"
fi
