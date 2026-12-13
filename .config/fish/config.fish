set -l _brew
if test -x /opt/homebrew/bin/brew
    set _brew /opt/homebrew/bin/brew
else if test -x /usr/local/bin/brew
    set _brew /usr/local/bin/brew
end
if test -n "$_brew"
    if test -z "$HOMEBREW_PREFIX"
        $_brew shellenv fish | source
    else if status is-login; or not contains -- "$HOMEBREW_PREFIX/bin" $PATH; or not contains -- "$HOMEBREW_PREFIX/sbin" $PATH
        # Restore Homebrew ahead of system paths on macOS login shells or restricted PATHs.
        fish_add_path --global --move --path "$HOMEBREW_PREFIX/bin" "$HOMEBREW_PREFIX/sbin"
    end
end

set -gx EDITOR "code --wait"

if status is-interactive
    # Homebrew's mise activates itself in fish; activate it here everywhere else.
    if not functions -q mise; and command -q mise
        mise activate fish | source
    end

    command -q starship && starship init fish --print-full-init | source

    # 1Password CLI completions (Homebrew installs these automatically on macOS)
    if command -q op; and not path filter -q -f $fish_complete_path/op.fish
        op completion fish | source
    end

    # zoxide (https://github.com/ajeetdsouza/zoxide)
    command -q zoxide && zoxide init fish | source
end
