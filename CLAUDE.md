# Dotfiles

## Installation

`make.sh` is the whole install: it symlinks each top-level file/dir in this repo to its `~/.<name>` counterpart (so edits take effect immediately without reinstalling), then installs oh my zsh, the Brewfile and the mise config, and Claude Code. Every step is skipped when already satisfied, so it stays safe and cheap to re-run — which is the normal reason to run it. Two orderings inside it are load-bearing: oh my zsh must precede the symlink loop (its installer replaces an existing `~/.zshrc`, and its own check matches symlinks too, via `-h`), and `mise install` must follow both the `config/` links (it reads `~/.config/mise/config.toml`) and the Brewfile (which installs mise). Only tracked files are linked, so a new file under `config/` does nothing until it is `git add`ed.

`claude/` is the exception to the symlinking: `~/.claude` holds megabytes of local session state (history, credentials, plugin installs) alongside shared config, so rather than symlinking the whole directory, `make.sh` symlinks only `claude/{CLAUDE.md,keybindings.json}` individually into the real `~/.claude/`. Adding another shared file under `claude/` means adding it to `make.sh`'s `claude_files` list too, not just the `.gitignore` allowlist. Personal skills are the exception that needs neither: each `claude/skills/<name>/` is symlinked to `~/.claude/skills/<name>` automatically, the way `config/` dirs are, so a new skill is just a new folder there. `~/.claude/skills` itself stays real because plugins and work tooling install their own skills into it.

`~/.claude/settings.json` is generated, not symlinked. It is the only user-scope settings file Claude Code reads (there is no user-level `settings.local.json`), and `/plugin install`, `/model`, `/config` and theme changes all write to it — symlinked, every machine-specific install landed in the tracked file. `make.sh` deep-merges `claude/settings.json` (every machine) with the untracked `~/.claude/settings.machine.json` (work plugins, private marketplaces, machine-only hooks and permissions): objects merge by key, arrays concatenate, the machine file wins on a scalar. Claude's writes go to the generated file, so `make.sh` rewrites it only while it still matches the last generation; otherwise it prints the diff and leaves it alone until each change is moved into one of the two inputs. Edit those, never the generated file. Machine-only instructions follow the same idea: an untracked file `@`-imported from `claude/CLAUDE.md`, as `@RTK.md` is.

`zshrc` sources every `zsh/*.zsh` in this repo, resolved relative to its own real path, so those files work without `make.sh` having run.

## Where a new dependency goes

Nothing is installed by hand. Pick the home by *how the thing updates itself*, then run `./make.sh`:

- **A language used only in some repos** (go, java, elixir), **and its LSP** (gopls, elixir-ls) → that repo, not here: its `mise.toml`, or an untracked `mise.local.toml` (in `.git/info/exclude`, like `.nvim.lua` below) when the repo's file shouldn't change. mise merges the two, the local file winning. An LSP goes global only when its runtime does (ruby-lsp, basedpyright), since a global gopls would need a global go. neovim's `vim.lsp.enable` skips a server whose binary isn't on PATH, and format-on-save is guarded the same way, so a repo without one stays quiet.
- **An everyday language runtime (node, python, ruby), or a tool that belongs to one** → `config/mise/config.toml`, by running `mise use -g <tool>@<version>`, which edits that tracked file. "Belongs to one" means installed from a language's package registry (`npm:`, `pipx:`, `gem:`) or run on a mise-managed runtime. This holds, here or in a repo's mise file, even when Homebrew has a formula for it: the formula pins one global version and can pull in a second copy of the runtime (brew's `elixir-ls` brings its own elixir and erlang), while mise lets a repo pin the version its CI uses. mise installs each such tool on its own, so changing the runtime's version doesn't strand it. A repo's own `mise.toml` / `.ruby-version` / `.nvmrc` / `.python-version` overrides the global versions inside that repo.
- **Any other formula or cask** (standalone programs, C libraries) → `Brewfile`. macOS-only entries get `if OS.mac?`; the file is shared with Linux, where `cask` doesn't exist.
- **Ships its own updater** (Claude Code) → a step in `make.sh`, never a manifest. A formula would install a second copy that competes with the self-updater.
- **Installs itself** (tpm, cloned by `tmux.conf`; nvim plugins, installed by lazy.nvim, which `init.lua` clones first) → nothing at all. Neither gets an entry in a manifest here. The difference between them is reproducibility: nvim's versions are pinned by the tracked `config/nvim/lazy-lock.json`, so `:Lazy restore` reproduces them exactly on another machine, while tpm has no lockfile and clones each plugin's default branch. Both install outside this repo's reach — lazy under `~/.local/share/nvim`, tpm under `config/tmux/plugins/`, which is gitignored for that reason.
- **Platform-specific git config** → `gitconfig_darwin` / `gitconfig_linux`, which `make.sh` links to `~/.gitconfig_os`. Git has no OS conditional; `includeIf` matches only gitdir, branch and remote url.
- **A secret** → never a tracked file, and never exported into every shell: an exported variable reaches every process, Claude Code and each command it runs included. Let the tool that needs it read it from where it already lives, the way `gh` reads its token from the keychain on each call.
- **Machine-specific anything else** → `~/.zshrc_local_overrides` or `~/.gitconfig_local_overrides`, both untracked and applied last.
- **A project's own toolchain** (typescript, say) → that project's `package.json`, not here.

Prose describing an install is a liability; the manifest that performs it can't drift. When both exist, delete the prose.

## Adding files to tracked directories

`claude/` is gitignored by default with explicit allowlist exceptions. Before adding a new file inside it, add a `!path/to/file` exception to `.gitignore` or it won't be tracked.

`config/` is not: `~/.config` is a real directory, and `make.sh` symlinks each *tracked* `config/<dir>` into it, so app state never lands in this repo. Tracking a new app's config means moving its real `~/.config/<dir>` into `config/`, `git add`ing what should be shared, and re-running `./make.sh` to link it back. Files an app writes beside its config inside a tracked dir (tpm's `tmux/plugins/`) get a plain ignore line in `.gitignore`.

## Worktree management (`wt`)

`zsh/worktree.zsh` defines `wt`, which pairs a git worktree with a tmux session. It replaces the old `/new-worktree`, `/connect-worktree`, and `/close-worktree` Claude skills so worktree navigation doesn't require Claude.

- `wt new [-l layout] [-b base] <branch>` — branches off `origin`'s default branch, or off `-b`'s ref (an exact ref, or a fuzzy fragment resolved through `fzf` over every local and remote branch; `<TAB>` completes the same set). Creates a worktree at `$WORKTREE_HOME/<repo>/<branch-suffix>`, starts a session and switches to it. The current checkout is never touched.
- `wt open [-l layout] [branch]` — opens (or jumps to) the session for an existing worktree
- `wt close [branch]` — removes the worktree, deletes the branch, kills the session. Prompts if the branch is unmerged or the tree is dirty.

`open` and `close` accept an exact branch (full name, suffix, or worktree directory name), a fuzzy fragment, or nothing at all. Exact matches are used directly; anything else goes to `fzf` with the argument as the starting query. `open` auto-accepts a single fuzzy hit, `close` never does — it always makes you confirm the selection, so a typo can't delete the wrong worktree.
- `wt ls` — lists worktrees, marking those with a live session
- `wt layout [name]` — creates a per-repo tmuxinator layout (name defaults to the repo's) and sets this repo's `wt.layout` to it
- `wt prune` — deletes every local branch whose upstream is gone (the remote
  branch was deleted, which here means the PR merged), removing each one's
  worktree and tmux session too. Lists what it will do and asks once.

`prune` trusts `[gone]` rather than re-checking merge status, because a
squash-merged branch is not an ancestor of `origin/<default>` and so always
looks unmerged — that is exactly why it confirms the batch up front. It sets
`WT_ASSUME_YES` so `_wt_close` doesn't re-ask per branch, which deliberately
does *not* extend to the dirty-worktree force prompt: deleting a merged branch
is recoverable from the reflog, discarding uncommitted work is not. Branches
with no worktree are a plain `git branch -D`, since there is nothing else to
tear down.

Prefer it over the `commit-commands` plugin's `/clean_gone`, which greps `git
branch -v` for a literal `[gone]`. Git writes `[origin/<branch>: gone]`, and
only under `-vv`, so that command matches nothing and reports success having
deleted nothing; it also leaves the tmux session of any worktree it removes
running. `wt prune` detects with `git for-each-ref
--format='%(refname:short) %(upstream:track)'` instead.

Sessions are named after the branch suffix (everything after the last `/`). `WORKTREE_HOME` defaults to `$DEVHOME/.worktrees` (`~/.worktrees` if `DEVHOME` is unset) — hidden so the duplicate checkouts stay out of `fd`/`rg`/fzf runs over the dev dir. `zshrc` exports the common-location vars before it sources `zsh/*.zsh` so `DEVHOME` is visible there.

## tmuxinator layouts

`mux start default` opens three windows: `nvim`, `claude`, `zsh`, rooted at the current directory. Override with env vars:

```
PROJECT_ROOT=<path> PROJECT_NAME=<name> mux start default --no-attach
```

`wt` uses `default` unless the repo sets another layout from `config/tmuxinator/`. `wt layout [name]` does both halves of that in one call — writes `config/tmuxinator/<name>.yml` seeded from `default.yml`, sets `wt.layout`, and opens the file in `$EDITOR`. It never overwrites an existing layout, so re-running it in another repo is how you point that repo at the same one. By hand it is:

```
git config wt.layout personalsite     # this repo
git config --global wt.layout <name>  # personal default everywhere
```

Seeding from `default.yml` rather than `mux new` is the point of the subcommand: `mux new`'s template hardcodes `name:`, and a layout whose name doesn't come from `PROJECT_NAME` starts a session under the wrong name *and still exits 0*, which surfaces later as a confusing "can't find session". The generated file keeps `default.yml`'s `ENV[...] ||` form and only swaps the fallbacks for this repo's name and main-worktree root, written with a leading `~` (tmuxinator expands it) so the file still works on a machine with a different home.

Local git config lives in `.git/config`, so this never gets committed to a shared repo and needs no `.gitignore` entry, and every worktree of the repo reads the same value. Resolution order is `wt -l <layout>` → local → global → `default`. Any layout `wt` drives has to read `PROJECT_ROOT`/`PROJECT_NAME` the way `default.yml` does.

## Claude behavior across all repos

Coding style and behavior preferences that apply everywhere, not just this repo, live in [`claude/CLAUDE.md`](claude/CLAUDE.md) (symlinked to `~/.claude/CLAUDE.md`) rather than here.

## TypeScript LSP is `tsc --lsp`, not typescript-language-server

TypeScript 7 (the native port) dropped `tsserver`, which
`typescript-language-server` needs, so neovim uses lspconfig's `tsc` server
instead: TS 7's own `tsc --lsp --stdio`. It uses the project's
`node_modules/.bin/tsc` when that is 7+; otherwise (no local typescript, or a
local 5.x with no `--lsp`) it falls back to the global `npm:typescript` from
mise. In a 5.x repo the editor therefore checks with 7.x while CI uses 5.x, so
diagnostics can disagree; upgrade the project rather than pinning anything
here. Claude Code's `typescript-lsp` plugin runs `typescript-language-server`,
so it is not enabled in `claude/settings.json` and the brew package is gone.

## Repo-specific Neovim config without touching the repo

`init.lua` sets `opt.exrc = true` / `opt.secure = true`, so Neovim auto-sources a `.nvim.lua` (or `.nvimrc`/`.exrc`) found in the cwd on startup, prompting `:trust` the first time. Use this for config that only makes sense in one repo (e.g. a clangd `--query-driver` glob pointing at a project's custom compiler wrapper) instead of adding repo-specific logic to this dotfiles repo.

To keep the file out of a shared repo you don't want to commit to: add it to `.git/info/exclude` (the local, untracked sibling of `.gitignore` — lives inside `.git/`, never part of the working tree, never seen by anyone else who clones the repo) rather than editing the repo's tracked `.gitignore`. For a repo used via multiple git worktrees, `.git/info/exclude` lives in the shared common git dir, so one entry covers every worktree — but `.nvim.lua` itself is a real file in the working tree, so it has to exist (or be symlinked in) per worktree, and gets `:trust`ed separately per path.

To make new worktrees pick it up automatically without touching `wt` (which is repo-agnostic) or anything tracked: keep the real file in the main worktree and drop a `.git/hooks/post-checkout` in that repo that symlinks it into `$(pwd)` whenever `$(pwd)` isn't the main worktree. `git worktree add` runs `post-checkout` in the worktree it just created (as does an ordinary branch checkout), and `.git/hooks/` — like `info/exclude` — lives in the shared common git dir, so installing the hook once covers every worktree, present and future. Symlink the file into any worktrees that already existed before the hook went in; the hook only fires on checkouts from that point on.
