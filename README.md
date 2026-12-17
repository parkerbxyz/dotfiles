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

Check the current repo for [unfinished work](script/repo-maintenance):

```sh
repo-maintenance
```

Fetch from `origin` and delete local branches only if their work reached the default branch and their remote branch is gone:

```sh
repo-maintenance prune
```

Pruning leaves staged, modified, and untracked files untouched. It keeps the default branch and all branches checked out in any worktree.

Add `-n` to preview cleanup without fetching or deleting anything.

Add `--recursive` to either command to scan repos in the current folder and its subfolders.

### Test the scripts

Run `bats test/` from the repo root. The setup tests use a temporary home folder so they won't change your personal settings.
