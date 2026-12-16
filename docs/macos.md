# macOS

Run this in Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/parkerbxyz/dotfiles/main/script/install | bash
```

If Homebrew is missing, the [installer](../script/install) installs it first. Homebrew installs the Xcode Command Line Tools if needed so Git is available for the initial clone.

The installer then clones this repo to `~/.dotfiles` and runs the [bootstrap script](../script/bootstrap).

If `~/.dotfiles` already exists, the installer stops without making changes. To use your existing checkout, run `~/.dotfiles/script/bootstrap` instead.

To skip the preview and confirmation, pass `--yes` to the bootstrap script:

```sh
curl -fsSL https://raw.githubusercontent.com/parkerbxyz/dotfiles/main/script/install | bash -s -- --yes
```

Or do the same by hand:

1. Clone this repository. If macOS prompts you to install the Xcode Command Line Tools, finish the installation and run the command again.

   ```sh
   git clone https://github.com/parkerbxyz/dotfiles.git ~/.dotfiles
   ```

2. Run the bootstrap script:

   ```sh
   ~/.dotfiles/script/bootstrap
   ```

## What to expect

Setup and mise must use the same home folder. If `MISE_TILDE_HOME` points elsewhere, unset it before running setup.

The bootstrap script installs the tools it needs, then previews the changes and asks for confirmation. If `~/.config` doesn't exist, setup links it to the repo after confirmation, before apps or GitHub CLI can create a folder there.

If a file or folder blocks a dotfile link, mise lists the conflicts and stops, even with `--yes`. Setup doesn't move or back up your files.

If a [Brewfile](../Brewfile) install fails, the script continues and reports the error at the end. You can safely rerun it.

## Migrating existing settings

The Mac uses one link from `~/.config` to `~/.dotfiles/.config`. If that link already points to the repo, leave it alone. Setup stops rather than redirecting a link to another folder.

1. Compare any conflicting files with the repo's versions. For an existing `~/.config`, review the whole folder, including settings the repo doesn't have.
2. Keep a separate backup. Merge the settings you want into the repo's copies and check relative links. Keep private settings out of Git.
3. Move the conflicting files or folder aside yourself. If `~/.config` is a link, move only the link, not its target. Rerun `~/.dotfiles/script/bootstrap`.

## Config environments

The [work config](../.config/mise/config.work.toml) adds to the shared settings. On managed Macs (MDM), the bootstrap script selects `work` by default.

Set `MISE_ENV=work` to include the work config or `MISE_ENV=personal` to skip it. Future runs use the same environment unless you choose another.

```sh
MISE_ENV=work ~/.dotfiles/script/bootstrap
```

## 1Password

When a dotfile needs a secret, mise checks the environment first, then uses [fnox](https://fnox.jdx.dev) to read it from 1Password.

If the lookup fails:

1. Sign in to 1Password and enable **Settings → Developer → Integrate with 1Password CLI**.
2. If you have multiple accounts, run `op signin` to select the right one.
3. Retry the command that failed.

## Manage packages

Use `--global` to target your global Brewfile instead of the current project's. The [macOS config](../.config/mise/config.macos.toml) sets [this Brewfile](../Brewfile) as the global one.

| Command | Purpose |
| --- | --- |
| `brew bundle list --global` | List packages in the Brewfile |
| `brew bundle check --global --verbose` | Show missing or outdated packages |
| `brew bundle install --global` | Install or upgrade packages |

After installing or removing apps, run the [Brewfile updater](../script/update-brewfile), then commit the changes:

```sh
~/.dotfiles/script/update-brewfile
```

The updater needs `mas` and `code` to capture App Store apps and VS Code extensions. It skips some apps by design and warns about invalid App Store IDs.

## Find macOS preference keys

Run [PrefWatch](https://github.com/Gill0o/PrefWatch) while toggling a setting, then add the key to the [macOS config](../.config/mise/config.macos.toml):

```sh
prefwatch --no-console
```

- Omit `--no-console` to view changes in Console.app.
- Pass a domain to watch one app, for example `prefwatch com.apple.finder`.
- For system-wide preferences, run `sudo prefwatch`.
