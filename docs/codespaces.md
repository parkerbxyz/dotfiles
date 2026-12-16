# Codespaces

With [dotfiles turned on for Codespaces](https://docs.github.com/codespaces/setting-your-user-preferences/personalizing-github-codespaces-for-your-account#dotfiles), each new codespace sets itself up with [mise](https://mise.jdx.dev) from the [Codespaces config](../.config/mise/config.codespaces.toml), which says what it installs and links.

Setup leaves Git and GitHub CLI settings to Codespaces. It doesn't install the Mac's global Git ignore file or GitHub CLI extensions.

Setup and mise must use the same home folder. If `MISE_TILDE_HOME` points elsewhere, unset it before running setup.

If `~/.dotfiles` is occupied by something other than this checkout, or a file or folder blocks a dotfile link, setup stops. It doesn't move or back up your files. Check the creation log, review the conflicts, and move them aside yourself before rerunning `script/setup-codespace` from the checkout.

Codespaces doesn't take VS Code settings or extensions from dotfiles, but Settings Sync can bring them.

To compare a codespace with the config:

```sh
mise bootstrap status
```
