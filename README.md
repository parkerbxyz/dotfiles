# Dotfiles

My system and application configuration files.

## Setup

- [macOS](docs/macos.md)
- [GitHub Codespaces](docs/codespaces.md)

## Day to day

### Add a dotfile

Create or move the file into the repo at its home-relative path. Files under a linked `~/.config` are already there.

This repo uses [Git to select which files to link](https://mise.jdx.dev/dotfiles/groups.html#adding-files-to-a-group). Stage the file with `git add`, then run:

```sh
mise dot apply
```

For a different destination, add an entry under `[dotfile_groups.home.entries]` in the [shared config](.config/mise/config.toml).

### Check and apply changes

Run `mise bootstrap status` to see what differs from the config or `mise bootstrap --dry-run` to preview changes.

To pull and apply the latest changes:

```sh
git -C ~/.dotfiles pull && ~/.dotfiles/script/bootstrap
```

### Maintain repositories

- Run [repo-maintenance](script/repo-maintenance) to see unfinished work in the current repo, or add `--recursive` to scan a folder.
- Run [`git prune-branches -n`](script/git-prune-branches) to preview cleanup in one repo. Omit `-n` to delete only merged local branches whose upstream is gone.

### Test the scripts

Run `bats test/` from the repo root to test the scripts. To run one case, filter by name: `bats -f 'Dirty checkouts' test/`. Only the tests need [Bats](https://bats-core.readthedocs.io/), included in the [Brewfile](Brewfile).
