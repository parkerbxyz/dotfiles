#!/usr/bin/env bash
#
# mise bootstrap post-repos hook: fills pending secret-backed dotfiles from 1Password via fnox.
# Takes the path to fnox.toml. Never fails the run itself; if a secret still can't be read, the
# dotfiles phase stops at the entry that needs it.

# Comma-separated env var names of mise bootstrap secrets not currently available.
missing_secret_vars() {
  mise bootstrap secrets status --json 2>/dev/null |
    jq -r '[.[] | select(.state != "available") | .env] | join(",")' 2>/dev/null
}

# Unique paths of dotfile edits in missing or differs state.
pending_secret_targets() {
  mise dot status --json 2>/dev/null |
    jq -r '[.edits[]? | select(.state == "missing" or .state == "differs") | .path] | unique | .[]' 2>/dev/null
}

# Number of 1Password accounts visible to op, or 0 on error.
op_account_count() {
  op account list --format=json 2>/dev/null |
    jq -s '.[0] | length' 2>/dev/null || echo 0
}

# Ensures op has an account ready, prompting for setup or personal-account selection when needed.
ensure_op_ready() {
  local count
  count="$(op_account_count)"
  if [[ "${count}" -eq 0 ]]; then
    [[ -t 0 ]] || return 1
    open -a "1Password" 2>/dev/null
    read -rp "Sign in to 1Password, enable Settings → Developer → Integrate with 1Password CLI, then press Enter: " _ || return 1
    count="$(op_account_count)"
    [[ "${count}" -gt 0 ]] || return 1
  fi

  if [[ -z "${OP_ACCOUNT:-}" && "${count}" -gt 1 ]]; then
    [[ -t 0 ]] || return 1
    echo "Select your personal 1Password account:" >&2
    op signin || return 1
  fi
}

main() {
  local fnox_config="$1"
  command -v fnox >/dev/null && command -v op >/dev/null && command -v jq >/dev/null || return 0

  local missing_secrets
  missing_secrets="$(missing_secret_vars)"
  [[ -n "${missing_secrets}" ]] || return 0

  local target
  local targets=()
  while IFS= read -r target; do
    targets+=("${target}")
  done < <(pending_secret_targets)
  [[ "${#targets[@]}" -gt 0 ]] || return 0

  # MISE_NO_HOOKS=1 keeps pre-dotfiles.sh from running early with inherited backup variables.
  # Apply without fnox first so public-only edits (or already-set secrets) skip 1Password.
  local apply_output
  if apply_output="$(MISE_NO_HOOKS=1 mise dot apply --yes "${targets[@]}" 2>&1)"; then
    [[ -z "${apply_output}" ]] || printf '%s\n' "${apply_output}" >&2
    return 0
  fi

  ensure_op_ready || return 0

  MISE_NO_HOOKS=1 FNOX_TIMEOUT="${FNOX_TIMEOUT:-60s}" \
    fnox -c "${fnox_config}" exec --only "${missing_secrets}" -- \
    mise dot apply --yes "${targets[@]}" || true
}

main "$@"
