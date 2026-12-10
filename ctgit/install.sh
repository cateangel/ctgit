#!/usr/bin/env bash
# Install cmt: copy the script into ~/.local/bin
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$HOME/.local/bin"
install -m755 "$HERE/cmt" "$HOME/.local/bin/cmt"
echo "cmt installed to $HOME/.local/bin/cmt"
echo "Make sure ~/.local/bin is in PATH, then: cmt done <repo> <description>"
echo "opencode V2 plugin: $HERE/.opencode/plugins/cmt/index.ts"
echo "  -> copy to <project>/.opencode/plugins/cmt/index.ts (or ~/.config/opencode/plugins/cmt/index.ts)"
