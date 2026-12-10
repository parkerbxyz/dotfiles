if status is-interactive
    # Commands to run in interactive sessions

    # Homebrew's mise turns itself on in fish; elsewhere, such as in a codespace, do it here.
    set -q MISE_SHELL; or begin; command -q mise && mise activate fish | source; end

    command -q starship && starship init fish | source

    # VS Code shell integration
    # https://code.visualstudio.com/docs/terminal/shell-integration
    string match -q "$TERM_PROGRAM" "vscode"
        and . (code --locate-shell-integration-path fish)

    # 1Password CLI shell completion (https://developer.1password.com/docs/cli)
    command -q op && op completion fish | source

    # zoxide (https://github.com/ajeetdsouza/zoxide)
    command -q zoxide && zoxide init fish | source
end

# Configure Homebrew shell environment
if test -x /opt/homebrew/bin/brew
    eval "$(/opt/homebrew/bin/brew shellenv)"
end
