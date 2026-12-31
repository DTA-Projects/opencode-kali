#!/usr/bin/env bash
# Regression tests. All package operations are mocked; no sudo, accounts,
# system configuration or actual OpenCode user configuration is touched.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
INSTALLER="$ROOT/scripts/kali-opencode-install.sh"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
[[ "$EUID" != 0 ]] || { echo "Run tests as a regular user, not root." >&2; exit 1; }

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "PASS: $*"; }
assert_absent() { [[ ! -e "$1" && ! -L "$1" ]] || fail "Unexpected path: $1"; }
assert_no_apt() { [[ ! -s "$LOG" ]] || fail "Unexpected privileged operation"; }

fixture() {
  FIXTURE="$TMP/$1"
  mkdir -p "$FIXTURE/home"
  LOG="$FIXTURE/apt.log"
  OUTPUT="$FIXTURE/output"
  CONFIG="$FIXTURE/home/.config/opencode"
  : > "$LOG"
}

run_installer() {
  # The quoted script is intentionally evaluated by the child Bash process.
  # shellcheck disable=SC2016
  env -u KALI_USER_PASS -u OPENCODE_KALI_MINIMAL -u OPENCODE_KALI_FULL -u INSTALL_GH \
      -u XDG_CONFIG_HOME -u OPENCODE_CONFIG_DIR -u BASH_ENV \
      -u TEST_KALI -u TEST_OPENCODE -u TEST_APT_FAIL -u TEST_RACE \
      HOME="$FIXTURE/home" TEST_LOG="$LOG" "$@" \
      bash -c '
        source "$1"
        is_kali() { [[ "${TEST_KALI:-1}" == 1 ]]; }
        has_opencode() { [[ "${TEST_OPENCODE:-1}" == 1 ]]; }
        run_as_root() {
          printf "%s\n" "$*" >> "$TEST_LOG"
          if [[ "${TEST_APT_FAIL:-}" == update && "$*" == *" update" ]]; then
            return 7
          fi
          if [[ "${TEST_APT_FAIL:-}" == install && "$*" == *" install "* ]]; then
            return 7
          fi
        }
        # Simulate a competing writer arriving immediately before publishing.
        ln() {
          if [[ "${TEST_RACE:-0}" == 1 ]]; then
            printf "concurrent agent\n" > "${@: -1}"
            return 1
          fi
          command ln "$@"
        }
        main
      ' _ "$INSTALLER" > "$OUTPUT" 2>&1
}

expect_failure() {
  if run_installer "$@"; then
    cat "$OUTPUT" >&2
    fail "Expected installer to reject this fixture"
  fi
}

fixture fresh
run_installer
cmp "$ROOT/agent/kali.md" "$CONFIG/agents/kali.md"
[[ "$(stat -c '%a' "$CONFIG/agents/kali.md")" == 600 ]] || fail "Agent permissions"
[[ "$(stat -c '%a' "$CONFIG/agents")" == 700 ]] || fail "Directory permissions"
[[ -O "$CONFIG/agents/kali.md" ]] || fail "Agent ownership"
if compgen -G "$CONFIG/agents/.kali.md.*" >/dev/null; then fail "Temporary file leaked"; fi
grep -Fx '/usr/bin/apt-get -o APT::Update::Error-Mode=any update' "$LOG"
grep -Fx '/usr/bin/apt-get install git curl nmap sqlmap gobuster ffuf hydra john hashcat metasploit-framework' "$LOG"
[[ "$(wc -l < "$LOG")" == 2 ]] || fail "Unexpected privileged operation"
ok "fresh user-owned configuration and apt-only privilege"

printf 'custom agent\n' > "$CONFIG/agents/kali.md"
printf '{"custom":true}\n' > "$CONFIG/opencode.json"
run_installer
[[ "$(cat "$CONFIG/agents/kali.md")" == 'custom agent' ]] || fail "Existing agent overwritten"
[[ "$(cat "$CONFIG/opencode.json")" == '{"custom":true}' ]] || fail "Existing configuration changed"
grep -Fq 'Existing agent preserved' "$OUTPUT"
ok "rerun preserves existing agent and settings"

fixture legacy
mkdir -p "$CONFIG/agent"
printf 'legacy agent\n' > "$CONFIG/agent/kali.md"
run_installer
[[ "$(cat "$CONFIG/agent/kali.md")" == 'legacy agent' ]] || fail "Legacy agent overwritten"
assert_absent "$CONFIG/agents/kali.md"
ok "legacy agent preserved without duplicate"

fixture xdg
run_installer XDG_CONFIG_HOME="$FIXTURE/config with spaces" INSTALL_GH=1
cmp "$ROOT/agent/kali.md" "$FIXTURE/config with spaces/opencode/agents/kali.md"
assert_absent "$CONFIG"
grep -Fx '/usr/bin/apt-get install git curl nmap sqlmap gobuster ffuf hydra john hashcat metasploit-framework gh' "$LOG"
ok "absolute XDG directory, lean packages and apt-only optional gh"

fixture full
run_installer OPENCODE_KALI_FULL=1 INSTALL_GH=1
grep -Fx '/usr/bin/apt-get install kali-linux-headless git curl gh' "$LOG"
ok "full package set is opt-in and supports optional gh"

fixture explicit_minimal
run_installer OPENCODE_KALI_FULL=0
grep -Fx '/usr/bin/apt-get install git curl nmap sqlmap gobuster ffuf hydra john hashcat metasploit-framework' "$LOG"
ok "explicit full=0 selects minimal packages"

fixture legacy_minimal
run_installer OPENCODE_KALI_MINIMAL=1
grep -Fx '/usr/bin/apt-get install git curl nmap sqlmap gobuster ffuf hydra john hashcat metasploit-framework' "$LOG"
grep -Fq 'deprecated; use OPENCODE_KALI_FULL=0' "$OUTPUT"
ok "legacy minimal=1 remains minimal with migration warning"

for setting in 0 ""; do
  fixture "legacy_full_${setting:-empty}"
  run_installer "OPENCODE_KALI_MINIMAL=$setting"
  grep -Fx '/usr/bin/apt-get install kali-linux-headless git curl' "$LOG"
  grep -Fq 'deprecated; use OPENCODE_KALI_FULL=1' "$OUTPUT"
done
ok "legacy minimal=0 and empty retain full selection with migration warning"

fixture conflicting_options
expect_failure OPENCODE_KALI_FULL=1 OPENCODE_KALI_MINIMAL=1
assert_no_apt
assert_absent "$CONFIG"
expect_failure OPENCODE_KALI_FULL=0 OPENCODE_KALI_MINIMAL=1
assert_no_apt
assert_absent "$CONFIG"
ok "combining old and new options fails before apt"

fixture legacy_password
expect_failure KALI_USER_PASS=fixture-value
if grep -Fq 'fixture-value' "$OUTPUT"; then fail "Legacy value was logged"; fi
assert_no_apt
assert_absent "$CONFIG"
ok "legacy password input rejected without disclosure"

fixture invalid
for setting in OPENCODE_KALI_MINIMAL=yes OPENCODE_KALI_FULL=2 OPENCODE_KALI_FULL= INSTALL_GH=2 TEST_KALI=0 TEST_OPENCODE=0 \
               OPENCODE_CONFIG_DIR=custom XDG_CONFIG_HOME=relative XDG_CONFIG_HOME=/some/../other; do
  expect_failure "$setting"
  assert_no_apt
  assert_absent "$CONFIG"
done
ok "invalid input, non-Kali and missing prerequisites fail before apt"

fixture missing_source
mkdir -p "$FIXTURE/checkout/scripts"
cp "$INSTALLER" "$FIXTURE/checkout/scripts/"
ORIGINAL_INSTALLER="$INSTALLER"
INSTALLER="$FIXTURE/checkout/scripts/kali-opencode-install.sh"
expect_failure
INSTALLER="$ORIGINAL_INSTALLER"
assert_no_apt
assert_absent "$CONFIG"
ok "missing bundled agent fails without remote fallback"

fixture symlink
mkdir -p "$FIXTURE/outside"
ln -s "$FIXTURE/outside" "$FIXTURE/home/.config"
expect_failure
assert_no_apt
assert_absent "$FIXTURE/outside/opencode"
ok "symlinked parent is not followed"

fixture dangling
mkdir -p "$CONFIG/agents"
ln -s "$FIXTURE/absent" "$CONFIG/agents/kali.md"
expect_failure
assert_no_apt
[[ -L "$CONFIG/agents/kali.md" ]] || fail "Existing symlink replaced"
assert_absent "$FIXTURE/absent"
ok "dangling agent symlink is preserved"

fixture invalid_path
mkdir -p "$CONFIG/agents/kali.md"
expect_failure
assert_no_apt
[[ -d "$CONFIG/agents/kali.md" ]] || fail "Existing directory replaced"
ok "non-file agent path rejected"

fixture update_failed
expect_failure TEST_APT_FAIL=update
[[ "$(wc -l < "$LOG")" == 1 ]] || fail "Package install attempted after update failure"
assert_absent "$CONFIG"
ok "apt update failure stops setup"

fixture install_failed
expect_failure TEST_APT_FAIL=install
[[ "$(wc -l < "$LOG")" == 2 ]] || fail "Unexpected apt operations"
assert_absent "$CONFIG"
ok "apt install failure stops agent setup"

fixture race
expect_failure TEST_RACE=1
[[ "$(cat "$CONFIG/agents/kali.md")" == 'concurrent agent' ]] || fail "Competing writer overwritten"
if compgen -G "$CONFIG/agents/.kali.md.*" >/dev/null; then fail "Temporary file leaked"; fi
ok "atomic publication refuses replacement and cleans its temporary file"

if bash -c 'source "$1"; require_regular_user 0' _ "$INSTALLER" > "$TMP/root.log" 2>&1; then
  fail "Root guard allowed UID 0"
fi
if bash < "$INSTALLER" > "$TMP/stdin.log" 2>&1; then
  fail "Installer accepted stdin"
fi
ok "root and stdin execution are rejected"

# Test the hook installer only inside disposable repositories with isolated
# Git configuration. Never change the caller's global config or hooks.
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$TMP/gitconfig"
unset GIT_CONFIG GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS GIT_DIR GIT_WORK_TREE
unset GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
unset GIT_TEMPLATE_DIR
make_hook_repo() {
  HOOK_REPO="$TMP/$1"
  git init -q --template= "$HOOK_REPO"
  mkdir -p "$HOOK_REPO/hooks" "$HOOK_REPO/.git/hooks"
  cp "$ROOT/hooks/install-hooks.sh" "$HOOK_REPO/hooks/"
  cp "$ROOT/hooks/pre-commit" "$HOOK_REPO/hooks/"
}

make_hook_repo hooks_fresh
sh "$HOOK_REPO/hooks/install-hooks.sh"
[[ "$(git -C "$HOOK_REPO" config --get core.hooksPath)" == hooks ]] || fail "Hook path missing"
sh "$HOOK_REPO/hooks/install-hooks.sh"
[[ -x "$ROOT/hooks/pre-commit" ]] || fail "Pre-commit hook is not executable"
ok "hook installer sets local path and is idempotent"

make_hook_repo hooks_existing
git -C "$HOOK_REPO" config --local core.hooksPath my-hooks
if sh "$HOOK_REPO/hooks/install-hooks.sh"; then fail "Existing hooksPath accepted"; fi
[[ "$(git -C "$HOOK_REPO" config --get core.hooksPath)" == my-hooks ]] || fail "Existing hooksPath changed"
ok "existing local hook setting preserved"

make_hook_repo hooks_global
git config --global core.hooksPath global-hooks
if sh "$HOOK_REPO/hooks/install-hooks.sh"; then fail "Inherited hooksPath accepted"; fi
[[ "$(git -C "$HOOK_REPO" config --get core.hooksPath)" == global-hooks ]] || fail "Inherited hook setting changed"
git config --global --unset core.hooksPath
ok "existing inherited hook setting preserved"

make_hook_repo hooks_default
printf '#!/bin/sh\nexit 0\n' > "$HOOK_REPO/.git/hooks/pre-commit"
chmod +x "$HOOK_REPO/.git/hooks/pre-commit"
if sh "$HOOK_REPO/hooks/install-hooks.sh"; then fail "Existing hook was bypassed"; fi
if git -C "$HOOK_REPO" config --get core.hooksPath; then fail "Hook path changed"; fi
[[ -x "$HOOK_REPO/.git/hooks/pre-commit" ]] || fail "Default hook changed"
ok "existing default hook preserved"

make_hook_repo hooks_symlink
rmdir "$HOOK_REPO/.git/hooks"
mkdir "$HOOK_REPO/linked-hooks"
ln -s "$HOOK_REPO/linked-hooks" "$HOOK_REPO/.git/hooks"
if sh "$HOOK_REPO/hooks/install-hooks.sh"; then fail "Symlinked hooks directory was bypassed"; fi
[[ -L "$HOOK_REPO/.git/hooks" ]] || fail "Hook directory link changed"
if git -C "$HOOK_REPO" config --get core.hooksPath; then fail "Hook path changed"; fi
ok "symlinked default hooks directory preserved"

echo "All installer regression tests passed."
