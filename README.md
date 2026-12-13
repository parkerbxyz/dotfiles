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

`script/bootstrap` installs Homebrew, [mise](https://mise.jdx.dev) and the GitHub CLI (or updates Homebrew's mise if it's too old for this config), then runs `mise bootstrap` to turn on Touch ID for `sudo`, install everything in the [`Brewfile`](Brewfile), sign in to the GitHub CLI, link the dotfiles, apply macOS settings and the Terminal profile, turn on the firewall, make fish the login shell, and check FileVault and the screen lock. [`config.toml`](.config/mise/config.toml) has what every machine gets, and [`config.macos.toml`](.config/mise/config.macos.toml) the macOS setup.

After those installs, it shows what `mise bootstrap` would do and asks before changing anything else; `--yes` skips the question. If a Brewfile item fails to install, setup continues but exits with an error at the end.

Right before the dotfiles are linked, app settings in an existing `~/.config` folder that the repo doesn't have are copied into the repo (if any can't be, it stops there), then real files where dotfile links go, such as that folder, are moved to `~/.pre-dotfiles-<time>`. It's safe to run again at any time.

A Mac managed by an organization (MDM) is set up as a work Mac, which also gets [`config.work.toml`](.config/mise/config.work.toml), and mise remembers that for later runs. To choose for yourself, set `MISE_ENV` when you run the script: `MISE_ENV=work` makes any Mac a work Mac, and `MISE_ENV=personal` sets up a managed Mac without the work config. Either choice is remembered too:

```sh
MISE_ENV=work ~/.dotfiles/script/bootstrap
```

Dotfile templates that pull secrets from 1Password use [fnox](https://fnox.jdx.dev) (configured in [fnox.toml](fnox.toml)). Bootstrap installs 1Password, the 1Password CLI, and fnox from the Brewfile, then fills in any missing values.

## Day to day

On macOS with mise active, `brew bundle --global` uses [this Brewfile](Brewfile). Without `--global`, Homebrew uses the current project's Brewfile.

| Command | Purpose |
| --- | --- |
| `brew bundle list --global` | List packages in the Brewfile |
| `brew bundle check --global --verbose` | Show missing or outdated packages |
| `brew bundle install --global` | Install or upgrade packages |

- After installing or removing apps, update the `Brewfile`, then commit it:

  ```sh
  ~/.dotfiles/script/update-brewfile
  ```

  The updater requires `mas` and `code` to capture App Store apps and VS Code extensions. It warns and skips apps without a positive numeric App Store ID. It also skips GarageBand, iMovie, Keynote, Numbers, Pages, and Redacted. Redacted is no longer listed, so reinstall it from your App Store purchase history.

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

- To check for drift in mise:

  ```sh
  mise bootstrap status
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

- To find unfinished work, run [repo-maintenance](script/repo-maintenance) in a repository. The read-only `status` report starts with how many repos need attention. It lists those repos alphabetically, with one line per branch for changed files (including untracked files) and upstream status, followed by any stashes. A branch with no upstream may still have been pushed.

  ```sh
  ~/.dotfiles/script/repo-maintenance
  ~/.dotfiles/script/repo-maintenance status --recursive --root ~/github.com
  ~/.dotfiles/script/repo-maintenance prune --recursive -n
  ```

  Use `--root DIR` to choose another checkout. Only `--recursive` scans nested clones. It skips linked worktrees and uses each clone's own index.

- To preview cleanup in one repo, run [`git prune-branches -n`](script/git-prune-branches). The [mise config](.config/mise/config.toml) puts this command on your PATH. You can also run `~/.dotfiles/script/repo-maintenance prune -n` without mise. Both use the same script.

  Omit `-n` (`--dry-run`) to fetch and delete only local branches whose upstream is gone from `origin` **and** whose work reached the default branch. Previews use cached refs, so results can differ. Both modes skip dirty checkouts and keep the default branch, branches with stashes, and branches checked out in any worktree.

  For squash merges, both modes may query GitHub CLI. Cleanup keeps the branch unless its tip matches the merged PR's final commit and the merge landed on the default branch.

  If pruning fails in one repo, a recursive sweep continues and exits nonzero.

See the [docs](docs/) directory for additional documentation.
