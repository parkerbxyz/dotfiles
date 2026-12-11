# Codespaces

With [dotfiles turned on for Codespaces](https://docs.github.com/codespaces/setting-your-user-preferences/personalizing-github-codespaces-for-your-account#dotfiles), each new codespace sets itself up with [mise](https://mise.jdx.dev), using the [Codespaces config](../.config/mise/config.codespaces.toml) instead of the Mac setup.

## What a codespace gets

- fish as the login shell, with the Starship prompt
- mise in fish, bash and zsh
- Only the dotfiles a codespace needs: fish, Starship, the GitHub CLI, Git and mise
- [Commit signing from Codespaces](https://docs.github.com/codespaces/managing-your-codespaces/managing-gpg-verification-for-github-codespaces) instead of 1Password

Files already where a dotfile goes are moved to a dated `~/.pre-dotfiles-…` folder, not overwritten.

## What it doesn't get

VS Code settings and extensions. Codespaces doesn't take them from dotfiles, but Settings Sync can bring them.

## Checking a codespace

To compare a codespace with the config:

```sh
mise bootstrap status
```
