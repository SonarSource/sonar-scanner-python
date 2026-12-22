#!/usr/bin/env bash
# Prints the state of the mise-managed Poetry installation, to find out why `poetry` cannot be executed on CI.
# Diagnostic only: it never fails the job.
set -u

label="${1:-diagnose}"
mise_dir="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
poetry_bin_dir="$(ls -d "$mise_dir"/installs/pipx-poetry/*/bin 2>/dev/null | head -n 1)"

section() {
  echo "::group::[$label] $1"
}

run() {
  echo "+ $*"
  "$@" 2>&1 || echo "(exit code $?)"
}

section "Operating system and system Python"
run grep -E '^(PRETTY_NAME|VERSION_ID)=' /etc/os-release
run bash -c 'type -a python3 python; python3 --version'
echo "::endgroup::"

section "Poetry executable installed by mise (${poetry_bin_dir:-not found})"
if [[ -n "$poetry_bin_dir" ]]; then
  run ls -la "$poetry_bin_dir"
  run readlink -f "$poetry_bin_dir/poetry"
  run file -L "$poetry_bin_dir/poetry"
  echo "+ head -n 1 $poetry_bin_dir/poetry"
  head -n 1 "$poetry_bin_dir/poetry" 2>&1 || true
fi
echo "::endgroup::"

section "Interpreter used by the Poetry virtual environment"
shebang="$(head -n 1 "$poetry_bin_dir/poetry" 2>/dev/null | sed -n 's/^#!//p')"
interpreter="${shebang%% *}"
if [[ -n "$interpreter" ]]; then
  run ls -la "$interpreter"
  run readlink -f "$interpreter"
else
  echo "No shebang found in the poetry executable"
fi
echo "::endgroup::"

section "Pipx locations"
run sh -c "ls -la \"\${PIPX_HOME:-$HOME/.local/share/pipx}\" \"\${PIPX_BIN_DIR:-$HOME/.local/bin}\""
run sh -c "env | grep -E '^(PIPX|MISE)_' | sed -E 's/(TOKEN|PASSWORD)=.*/\\1=***/'"
echo "::endgroup::"

section "mise view of the tools"
run mise ls
run mise which poetry
echo "::endgroup::"

exit 0
