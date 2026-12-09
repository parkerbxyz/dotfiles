# Dotfiles

My system and application configuration files.

## New Mac setup

Run this in Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/parkerbxyz/dotfiles/main/script/install | bash
```

It installs Homebrew if it's missing (which also installs the Xcode Command Line Tools, so `git` works), then clones this repository to `~/.dotfiles` (or updates the clone already there, unless it has local changes) and runs `script/bootstrap`. To pass options to `script/bootstrap`, end the command with `bash -s --` and the options instead of `bash`:

```sh
curl -fsSL https://raw.githubusercontent.com/parkerbxyz/dotfiles/main/script/install | bash -s -- --yes
```

Or do the same by hand:

1. Clone this repository. If the Xcode Command Line Tools aren't installed yet, macOS offers to install them so `git` works.

   ```sh
   git clone https://github.com/parkerbxyz/dotfiles.git ~/.dotfiles
   ```

1. Run the bootstrap script:

   ```sh
   ~/.dotfiles/script/bootstrap
   ```

`script/bootstrap` installs Homebrew and [mise](https://mise.jdx.dev), then runs `mise bootstrap` to turn on Touch ID for `sudo`, install everything in the [`Brewfile`](Brewfile), link the dotfiles, apply macOS settings and the Terminal profile, turn on the firewall, make fish the login shell, check FileVault and the screen lock, and sign in to the GitHub CLI. [`config.toml`](.config/mise/config.toml) has what every machine gets, and [`config.macos.toml`](.config/mise/config.macos.toml) the macOS setup.

After installing Homebrew and mise (or updating Homebrew's mise if it's too old for this config), it shows what `mise bootstrap` would do and asks before changing anything else; `--yes` skips the question. Real files where dotfile links go, such as a `~/.config` folder, are moved to `~/.pre-dotfiles-<time>` right before the dotfiles are linked, and app settings from that `~/.config` that the repo doesn't have are copied back. It's safe to run again at any time.

A Mac managed by an organization (MDM) is set up as a work Mac, which also gets [`config.work.toml`](.config/mise/config.work.toml), and mise remembers that for later runs. To choose for yourself, set `MISE_ENV` when you run the script: `MISE_ENV=work` makes any Mac a work Mac, and an empty `MISE_ENV=` sets up a managed Mac without the work config. Either choice is remembered too:

```sh
MISE_ENV=work ~/.dotfiles/script/bootstrap
```

## Day to day

- After installing or removing apps, update the `Brewfile`, then commit it:

  ```sh
  ~/.dotfiles/script/update-brewfile
  ```

- To add a dotfile, put it in the repo and `git add` it (only files Git tracks are linked), then link it:

  ```sh
  mise dot apply
  ```

  A file is linked at the same path in your home directory. Only one that should go somewhere else, like the VS Code settings, needs an entry under `[dotfile_groups.home.entries]` in [`config.toml`](.config/mise/config.toml). mise's [dotfiles docs](https://mise.jdx.dev/dotfiles/managed.html) cover the other `mise dot` commands.

- To check a Mac for drift:

  ```sh
  mise bootstrap status
  ```

  ```sh
  brew bundle check --file ~/.dotfiles/Brewfile
  ```

- To preview what a run would change:

  ```sh
  mise bootstrap --dry-run
  ```

- To catch another Mac up, run the bootstrap script again:

  ```sh
  ~/.dotfiles/script/bootstrap
  ```

See [docs/codespaces.md](docs/codespaces.md) for Codespaces.
