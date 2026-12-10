# Dotfiles

My system and application configuration files.

## New Mac setup

Run this in Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/parkerbxyz/dotfiles/main/script/install | bash
```

It installs Homebrew if it's missing (which also installs the Xcode Command Line Tools, so `git` works), then clones this repository to `~/.dotfiles` and runs `script/bootstrap`. If `~/.dotfiles` already exists, it stops before changing anything; run `~/.dotfiles/script/bootstrap` from there instead. To pass options to `script/bootstrap`, end the command with `bash -s --` and the options instead of `bash`:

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

`script/bootstrap` installs Homebrew, [mise](https://mise.jdx.dev) and the GitHub CLI (or updates Homebrew's mise if it's too old for this config), then runs `mise bootstrap` to turn on Touch ID for `sudo`, install the apps and tools listed in [`config.macos.toml`](.config/mise/config.macos.toml) and the VS Code extensions in the [`Brewfile`](Brewfile), sign in to the GitHub CLI, link the dotfiles, apply macOS settings and the Terminal profile, turn on the firewall, make fish the login shell, and check FileVault and the screen lock. [`config.toml`](.config/mise/config.toml) has what every machine gets, and [`config.macos.toml`](.config/mise/config.macos.toml) the macOS setup.

After those installs, it shows what `mise bootstrap` would do and asks before changing anything else; `--yes` skips the question. Right before the dotfiles are linked, app settings in an existing `~/.config` folder that the repo doesn't have are copied into the repo (if any can't be, it stops there), then real files where dotfile links go, such as that folder, are moved to `~/.pre-dotfiles-<time>`. It's safe to run again at any time.

A Mac managed by an organization (MDM) is set up as a work Mac, which also gets [`config.work.toml`](.config/mise/config.work.toml), and mise remembers that for later runs. To choose for yourself, set `MISE_ENV` when you run the script: `MISE_ENV=work` makes any Mac a work Mac, and `MISE_ENV=personal` sets up a managed Mac without the work config. Either choice is remembered too:

```sh
MISE_ENV=work ~/.dotfiles/script/bootstrap
```

Dotfile templates that pull secrets from 1Password use [fnox](https://fnox.jdx.dev) (configured in [fnox.toml](fnox.toml)). Bootstrap installs 1Password, the 1Password CLI, and fnox with the other packages, then fills in any missing values.

## Day to day

- After installing or removing apps, update the package list in `config.macos.toml` and the `Brewfile`, then commit them:

  ```sh
  ~/.dotfiles/script/update-packages
  ```

- To add a dotfile, put it in the repo and `git add` it (only files Git tracks are linked), then link it:

  ```sh
  mise dot apply
  ```

  A file is linked at the same path in your home directory. Only one that should go somewhere else, like the VS Code settings, needs an entry under `[dotfile_groups.home.entries]` in [`config.toml`](.config/mise/config.toml). mise's [dotfiles docs](https://mise.jdx.dev/dotfiles/managed.html) cover the other `mise dot` commands.

- To apply dotfiles with secrets from 1Password without running the full setup:

  ```sh
  fnox -c ~/.dotfiles/fnox.toml exec -- mise -C ~ dot apply
  ```

  If more than one 1Password account is signed in, run `op signin` first to pick your personal account.

- To check for drift:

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

- To catch another Mac up, pull the latest changes, then run the bootstrap script again:

  ```sh
  git -C ~/.dotfiles pull
  ```

  ```sh
  ~/.dotfiles/script/bootstrap
  ```

See the [docs](docs/) directory for additional documentation.
