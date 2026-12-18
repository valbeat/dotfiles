# dotfiles

## Installing

macOS defaults, dotfile symlinks, and Homebrew packages are all applied by
nix-darwin. Install Nix first (flakes enabled), e.g. the Determinate Systems
installer:

```shell
/bin/sh -c "$(curl --proto '=https' --tlsv1.2 -sSfL https://install.determinate.systems/nix)" -- install
```

Then clone the repo to the path `darwin/home.nix` expects and switch:

```shell
git clone git@github.com:valbeat/dotfiles.git ~/src/github.com/valbeat/dotfiles
cd ~/src/github.com/valbeat/dotfiles
MY_HOST=$(scutil --get LocalHostName)
sudo nix run nix-darwin -- switch --flake ".#$MY_HOST"   # first run (bootstrap)
nix run .#switch                                         # subsequent changes
```

This creates `$HOME` symlinks that resolve into this repo — editing a dotfile
here takes effect immediately, no rebuild needed.

## Homebrew packages

Taps, formulae, and casks are declared in `darwin/homebrew.nix` and synced by
`nix run .#switch` (via `brew bundle`; Homebrew itself must be installed).
Add or remove packages by editing that file. Activation does not uninstall
undeclared packages (`onActivation.cleanup = "none"`), so when removing one,
also run `brew uninstall`.

The remaining `Brewfile` holds only entries the module cannot express:
VS Code extensions (`brew bundle --file=Brewfile`) and a commented-out
go/npm install memo.

## Claude Code / Antigravity CLI settings

`~/.claude/settings.json` and `~/.gemini/antigravity-cli/settings.json` are **not tracked**
(`~/.gemini/settings.json` belonged to Gemini CLI and is no longer managed).
Claude Code writes runtime state into its file (`/model`, `/config`, auto
mode's per-project `autoMode` block, plugin installs) and Orca injects its
agent-status hooks into both on every launch, so committing the live file
leaks machine- and project-local state into this public repo.

The settings this repo owns (permissions, own hooks, plugins, UI
preferences) live in `darwin/claude.nix`. `nix run .#switch` merges them
into the live files with `darwin/claude/merge.jq`: managed keys win, keys the
module does not name pass through, and hooks are unioned so runtime-injected
entries survive. The merge is idempotent and covered by
`nix run .#test` (`tools/tests/test-merge-settings.sh`).

To change a setting, edit `darwin/claude.nix` and run `nix run .#switch`.
Editing `~/.claude/settings.json` directly still works for anything the
module does not manage; managed keys are reset on the next switch. Before
switching, `nix run .#settings-diff` shows exactly what would be reset (managed
keys changed locally via `/config`, `claude plugin install`, hand edits) so
you can port them to `darwin/claude.nix` first. It compares against the
`settings.nix.json` copy the last switch left beside each live file.

## Codex desktop shortcuts

`.codex/keybindings.json` disables the Mini shortcut (`Option + Space`) by
setting the `openAvatarOverlay` binding's `key` to `null`. Home Manager links
only this file to `~/.codex/keybindings.json`; the surrounding directory stays
local.

After merging and pulling `main`, run `nix run .#switch` and fully quit and
reopen the ChatGPT/Codex desktop app. An existing local file is backed up as
`keybindings.json.hm-backup`; port any other shortcuts you want to keep into
the tracked file before switching. Subsequent shortcut changes made in the
app write through the link and appear as changes in this repository.

## Claude Code plugins

All skills live in two plugin marketplaces. This repo has no
`.claude/skills/`:

- [valbeat/agent-plugins-private](https://github.com/valbeat/agent-plugins-private)
  (private, the default home) — `personal-tools` (including the
  environment-coupled skills such as `interrogate`, `rate-pace`, `worktree-cleanup`,
  `iterm2`, `hunk-review`), `skill-management`
- [valbeat/agent-plugins](https://github.com/valbeat/agent-plugins)
  (public, for generalized skills) — `writing`, `design`, `git-workflow`,
  `dev-workflow`, `skill-tools`

Skills are invoked with plugin namespaces (e.g. `/personal-tools:interrogate`,
`/git-workflow:commit`). Where a new skill goes and how to inventory existing
ones is defined in `/skill-management:skill-inventory`.

### Setup on a new machine

The private marketplace requires SSH access to GitHub (or `gh auth login`)
to work first. Then:

```shell
cd $HOME/dotfiles && git pull && nix run .#switch
```

`extraKnownMarketplaces` and `enabledPlugins` in `darwin/claude.nix`
declare everything; the switch merges them into `~/.claude/settings.json`
and Claude Code picks them up on next launch. If plugins do not install
automatically:

```shell
claude plugin marketplace add valbeat/agent-plugins
claude plugin marketplace add valbeat/agent-plugins-private
claude plugin install writing@valbeat-plugins        # repeat for the rest
claude plugin list                                   # verify all 7 enabled
```

### Updating skills

Edit skills in the marketplace clones
(`~/src/github.com/valbeat/agent-plugins{,-private}`), not here. After
pushing, sync each machine with:

```shell
claude plugin marketplace update
claude plugin update
```

Plugins declare a `version` in `plugin.json`; `update` skips a plugin until
its version is bumped, so bump it when releasing changes. Dotfiles-resident
skills still sync via plain `git pull`. For background auto-update of the
private marketplace, set `GITHUB_TOKEN` in the environment; manual
`marketplace update` needs no token.

## nix-darwin

macOS system settings (`darwin/system-defaults.nix`), dotfile symlinks
(`darwin/home.nix`, via home-manager), and Homebrew packages
(`darwin/homebrew.nix`) are managed declaratively with
[nix-darwin](https://github.com/nix-darwin/nix-darwin). This host uses
Determinate Nix, so nix-darwin's own Nix management is disabled
(`nix.enable = false`).

The flake exposes one configuration per host under `darwinConfigurations` in
`flake.nix`; the attribute name must match `scutil --get LocalHostName`.
Forks should add their own entry, and adjust `dotfilesDir` in
`darwin/home.nix` if the repo is cloned somewhere else.

Flake apps (run from the repo root):

| command | what it does |
| --- | --- |
| `nix run .#switch` | build and activate the system for this host (runs as root) |
| `nix run .#build` | dry-run build without activating; CI runs this on every PR |
| `nix run .#update` | pull the latest `main` and sync submodules |

Activation must run as root; `.#switch` wraps `sudo darwin-rebuild switch`.
On a machine that does not have `darwin-rebuild` yet, bootstrap once with:

```shell
MY_HOST=$(scutil --get LocalHostName)
sudo nix run nix-darwin -- switch --flake ".#$MY_HOST"
```

(`HOST` is read-only in zsh, so a different variable name is used.)

Roll back with `sudo darwin-rebuild --rollback`. The
`$HOME ... is not owned by you` warning printed under `sudo` is benign —
the flake still evaluates and every setting is applied correctly.

## Node.js: migrating projects from Volta to mise

Node.js is managed by [mise](https://mise.jdx.dev/) (`.config/mise/config.toml`,
linked to `~/.config/mise/config.toml`). The global default is Node 22.23.4.
mise reads `.nvmrc`, `.node-version` and `devEngines.runtime` in `package.json`,
but it does **not** read the `volta` field. A project whose only pin is
`"volta": { "node": "..." }` therefore falls back to the global default once
Volta is no longer on `PATH`.

Give each such project a version file that mise reads. For a personal
repository, add `.node-version` with the `volta.node` value:

```shell
jq -r '.volta.node // empty' package.json > .node-version
mise install
node -v   # should print the volta.node version
```

For a team repository, `mise.toml` (for example `[tools]` with
`node = "20.18.1"`) is an alternative, so the pin is visible to everyone.

Projects that pinned Node only with `volta.node` (checked 2026-12-17):

| repository | volta.node |
| --- | --- |
| valbeat/website | 22.23.4 |
| TechBowl-japan/techtrain-frontend | 22.23.4 |
| valbeat/remix-boilerplate | 22.14.0 |
| valbeat/zenn-docs | 22.15.1 |
| valbeat/slides | 23.11.0 |
| TechBowl-japan/techtrain-api | 24.22.1 |
| TechBowl-japan/jet-meijo-u-web | 20.18.1 |

The TechBowl-japan repositories are handled separately, in their own pull
requests after review. The `volta` field can stay in `package.json` for now.

pnpm: `"pnpm"` is enabled in `idiomatic_version_file_enable_tools`, so mise
provides the pnpm version declared in each repository's `package.json`
`packageManager`.

## Contribution

1. Fork ([https://github.com/valbeat/dotfiles/fork](https://github.com/valbeat/dotfiles/fork))
1. Create a feature branch
1. Commit your changes
1. Rebase your local changes against the `main` branch
1. Create a new Pull Request

## Author

[valbeat](https://github.com/valbeat)

## Codex CLI updates

Home Manager registers a daily 04:15 LaunchAgent that runs `brew upgrade --cask
codex`. Homebrew checks for updates before the upgrade; output and errors are
written to `~/Library/Logs/codex-update.log` and `codex-update-error.log`.
The Mac must have Homebrew installed and the user session active. An update
missed during sleep runs on wake.

Remove any older Volta installation with `volta uninstall @openai/codex` so
that its shim does not take precedence over the Homebrew cask. Check with
`which codex` and `codex --version`. Existing Codex sessions need a restart to
use the updated CLI.
