# ctgit (cmt)

Numbered git checkpoints, one counter per repository, numbering starts at 1. `cmt done` records a checkpoint and prints `cmt N`; `cmt back N` rolls back to it.

## Requirements

- `bash`, `git`, coreutils (`realpath`, `awk`, `sed`).
- Linux/POSIX shell.

## Install

```sh
git clone <this-repo> && cd ctgit
./install.sh
```

Installs the script to `~/.local/bin/cmt`. Ensure `~/.local/bin` is in `PATH`.

## Model

- A checkpoint is a normal git commit created by `cmt`. Each repo keeps its own counter and ledger.
- `cmt done` runs `git add -A`, commits the working tree, then appends a ledger entry. If the tree is clean, an empty commit is created so the checkpoint still maps to `HEAD`.
- Commits are authored as `cmt-checkpoint <cmt@localhost>`.
- Numbering is monotonic per repo. `back` never rewrites the ledger; a new safety checkpoint is recorded before the reset.
- Ledger entry format: `N|YYYY-MM-DD HH:MM:SS|/abs/path/repo|sha|description`.

## State

Default root: `${CMT_STATE_HOME:-${XDG_STATE_HOME:-$HOME/.local/state}/cmt}`

Per-repo directory: `<root>/repos/<repo-key>/` with:

- `counter` — last used checkpoint number;
- `ledger` — checkpoint journal;
- `path` — absolute repo path.

`<repo-key>` is the absolute path without the leading `/`, with `/` replaced by `__` (for example `home__cate__proj`).

Environment variables:

| Variable | Effect |
| :--- | :--- |
| `CMT_STATE_HOME=/path` | override state root |
| `CMT_STATE_IN_REPO=1` | store state in `<repo>/.git/cmt/` instead of the global root. Survives `git reset --hard`. |
| `CMT_BIN=/path/cmt` | binary used by the opencode plugin |

On first use of a repo, history is migrated from legacy shared journals (`~/.local/state/caelestia/cmt-ledger`, `~/.local/state/cmt/ledger`): entries for that repo are copied, deduplicated by number, and the counter is set to the maximum number. Reinstalling does not reset numbering.

## Commands

```sh
cmt done <repo> <description...>   # prints: cmt N
cmt back <N> [repo]                # safety checkpoint, then git reset --hard
cmt list [repo]                    # recent checkpoints
```

### done

- `repo` is resolved with `realpath -m`; it must contain a `.git` directory.
- All changes are staged (`git add -A`), including untracked files and edits made by others.
- On success the only stdout line is `cmt N`.
- The counter is incremented before the commit attempt; a failed commit is swallowed (`|| true`) and the ledger still records the current `HEAD`.

### back

- With `repo`: looks up `N` in that repo's ledger.
- Without `repo`: tries the current directory's repo, then every known repo. If `N` matches different entries in multiple repos, it aborts and asks for an explicit repo.
- Always records a safety checkpoint (`before rollback to <N>`) first, then runs `git reset --hard <sha>`.
- Prints the rollback line and the safety checkpoint number.
- Uncommitted work is preserved only through the safety checkpoint.

### list

- With `repo`: last 20 ledger entries.
- Without `repo`: last 5 entries of every known repo, with `== <path> ==` headers.

## OpenCode V2 integration

Plugin: `.opencode/plugins/cmt/index.ts`.

Install globally (all projects):

```sh
mkdir -p ~/.config/opencode/plugins/cmt
cp .opencode/plugins/cmt/index.ts ~/.config/opencode/plugins/cmt/index.ts
```

Or per project:

```sh
mkdir -p <project>/.opencode/plugins/cmt
cp .opencode/plugins/cmt/index.ts <project>/.opencode/plugins/cmt/index.ts
```

The plugin exposes a tool named `cmt`:

| Input | Values |
| :--- | :--- |
| `action` | `done`, `back`, `list` |
| `repo` | absolute repo path; defaults to the session project directory |
| `target` | `done`: description; `back`: checkpoint number `N` |

Binary resolution order: `$CMT_BIN` → `<project>/.opencode/cmt` → `<project>/cmt` → `cmt` from `PATH`.

The old OpenCode V1 tool `.opencode/tools/cmt.ts` is removed and does not work on V2.

Per-repo state wrapper (`.opencode/cmt` inside a project):

```sh
#!/usr/bin/env bash
CMT_STATE_IN_REPO=1 exec cmt "$@"
```

## Agent rules

- After every code task: `cmt done <repo> "<description>"`.
- The last line of the response must be `cmt N` exactly as returned.
- On "roll back to N": `cmt back N`.
- Pass the repo path explicitly. `cmt done .` fails unless the shell's working directory is inside a git repo.
- Never edit `counter`, `ledger`, or `path` manually.

## Caveats

- `cmt done` captures the entire working tree. Commit or stash unrelated work first if it must not be included.
- `back` uses `git reset --hard`: tracked changes after the target are discarded; untracked files remain.
- Checkpoint numbers are never reused; after `back`, new checkpoints continue from the last number.
- Tool messages and errors are printed in English on stderr; stdout success for `done` is always `cmt N`.
