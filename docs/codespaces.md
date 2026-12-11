# Codespaces

With [dotfiles turned on for Codespaces](https://docs.github.com/codespaces/setting-your-user-preferences/personalizing-github-codespaces-for-your-account#dotfiles), each new codespace runs `script/bootstrap`, which hands off to `script/setup` on Linux. That installs [mise](https://mise.jdx.dev) and runs `mise bootstrap` in the `codespaces` environment, which adds [`config.codespaces.toml`](../.config/mise/config.codespaces.toml) to [`config.toml`](../.config/mise/config.toml). It:

- installs fish and makes it the login shell, and installs Starship
- links only the fish, Starship, gh, Git and mise config, not the whole repo, and adds mise to the image's bash and zsh startup files (and Starship to zsh), moving any file in the way to `~/.pre-dotfiles-<time>`
- leaves out the 1Password commit signing in `.config/git/signing.gitconfig`, so [Codespaces can sign commits itself](https://docs.github.com/codespaces/managing-your-codespaces/managing-gpg-verification-for-github-codespaces)

Codespaces doesn't take VS Code settings or extensions from dotfiles. Settings Sync can bring them.

To check a codespace against the config later, run `mise bootstrap status`.
