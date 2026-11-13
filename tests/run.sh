#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
INPUT=$(mktemp --suffix=.md)
# A headless run can leave an untracked `Untitled` scratch file in the repo root
# when the session ends with an unnamed dirty buffer; remove it with the temp file.
trap 'rm -f "$INPUT" "$ROOT/Untitled"' EXIT
# `-c 'luafile'` instead of `-l`: script mode (`-l`) makes third-party
# `expand('<afile>')` autocmds (vimspector BufNew, vim-bookmarks, polyglot)
# raise E495/E5555, which never happens interactively. `-c` keeps the same
# assertions without that artefact. tests/headless.lua exits non-zero on
# failure via `cquit 1`.
nvim --headless -u "$ROOT/init.lua" "$INPUT" -c "luafile $ROOT/tests/headless.lua" -c 'qa!'
