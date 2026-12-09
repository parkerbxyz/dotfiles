# Dotfiles

My system and application configuration files.

## New Mac setup

1. Clone this repository. If the Xcode Command Line Tools aren't installed yet, macOS offers to install them so `git` works.

   ```sh
   git clone https://github.com/parkerbxyz/dotfiles.git ~/.dotfiles
   ```

1. Run the bootstrap script:

   ```sh
   ~/.dotfiles/script/bootstrap
   ```

   It turns on Touch ID for `sudo`, installs Homebrew and everything in the [`Brewfile`](Brewfile), links the dotfiles with `stow`, applies macOS settings (with `mise bootstrap`) and the Terminal profile, makes fish the login shell, and checks the firewall and FileVault. It's safe to run again at any time.

## Day to day

- After installing or removing apps, run `script/update-brewfile` and commit the `Brewfile`.
- To catch another Mac up, run `script/bootstrap` again.

See [docs/codespaces.md](docs/codespaces.md) for Codespaces.
