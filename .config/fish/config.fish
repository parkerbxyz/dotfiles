if test -n "$HOMEBREW_PREFIX"
    status is-login && fish_add_path --global --move --path "$HOMEBREW_PREFIX/bin" "$HOMEBREW_PREFIX/sbin"
else if test -x /opt/homebrew/bin/brew
    /opt/homebrew/bin/brew shellenv fish | source
end

set -gx EDITOR "code --wait"

if status is-interactive
    # Homebrew's mise activates itself in fish; activate it here everywhere else.
    if not functions -q mise; and command -q mise
        mise activate fish | source
    end

    command -q starship && starship init fish --print-full-init | source

    # 1Password CLI completions (Homebrew installs these automatically on macOS)
    command -q op && not path filter -q -f $fish_complete_path/op.fish && op completion fish | source

    # zoxide (https://github.com/ajeetdsouza/zoxide)
    command -q zoxide && zoxide init fish | source
end
