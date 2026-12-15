#!/usr/bin/env bash
#
# mise bootstrap post-repos hook: takes the fnox config and a dotfile target.
# If 1Password can't supply a missing value, the dotfiles phase reports it.

# Comma-separated env var names of mise bootstrap secrets not currently available.
missing_secret_vars() {
  mise bootstrap secrets status --json 2>/dev/null |
    jq -r '[.[] | select(.state != "available") | .env] | join(",")' 2>/dev/null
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
  local fnox_config="${1:?missing fnox config}"
  local target="${2:?missing dotfile target}"
  command -v fnox >/dev/null && command -v op >/dev/null && command -v jq >/dev/null || return 0

  local missing_secrets
  missing_secrets="$(missing_secret_vars)"
  [[ -n "${missing_secrets}" ]] || return 0

  # Apply only the requested file without running the backup hook early.
  local apply=(mise dot apply --quiet --yes -- "${target}")
  local apply_output
  apply_output="$(MISE_NO_HOOKS=1 "${apply[@]}" 2>&1)" && return 0
  if [[ "${apply_output}" != *"required bootstrap secrets are unavailable"* ]]; then
    printf '%s\n' "${apply_output}" >&2
    return 0
  fi

  ensure_op_ready || return 0

  MISE_NO_HOOKS=1 FNOX_TIMEOUT="${FNOX_TIMEOUT:-60s}" \
    fnox -c "${fnox_config}" exec --only "${missing_secrets}" -- "${apply[@]}" || true
}

main "$@"
