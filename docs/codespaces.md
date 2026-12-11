# Codespaces

With [dotfiles turned on for Codespaces](https://docs.github.com/codespaces/setting-your-user-preferences/personalizing-github-codespaces-for-your-account#dotfiles), each new codespace sets itself up with [mise](https://mise.jdx.dev) from the [Codespaces config](../.config/mise/config.codespaces.toml), which says what it installs and links. Files already where a dotfile goes are moved to a dated `~/.pre-dotfiles-…` folder, not overwritten.

Codespaces doesn't take VS Code settings or extensions from dotfiles, but Settings Sync can bring them.

To compare a codespace with the config:

```sh
mise bootstrap status
```
