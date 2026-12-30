#!/bin/sh
set -eu

# Failed dependency installation and generation must not destroy existing help.
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp "$root/Makefile" "$tmp/Makefile"
cp -R "$root/scripts" "$root/lua" "$tmp/"
mkdir -p "$tmp/bin" "$tmp/doc" "$tmp/fixture/lua/mini"
printf 'existing help\n' > "$tmp/doc/marker.txt"
cat > "$tmp/bin/git" <<'SH'
#!/bin/sh
[ "${CLONE_FAIL:-0}" = 0 ] || exit 128
mkdir -p .deps/mini.nvim
cp -R "$FIXTURE"/. .deps/mini.nvim/
SH
chmod +x "$tmp/bin/git"
cat > "$tmp/fixture/lua/mini/doc.lua" <<'LUA'
local M = {}
function M.setup() end
function M.generate()
  vim.fn.mkdir('doc', 'p')
  local file = assert(io.open('doc/overlook-setup.txt', 'w'))
  file:write('generated help\n')
  file:close()
  if vim.env.GENERATE_FAIL == '1' then error('generation failed') end
  local tags = assert(io.open('doc/tags', 'w'))
  tags:write('generated tags\n')
  tags:close()
end
return M
LUA
cd "$tmp"
export FIXTURE="$tmp/fixture" PATH="$tmp/bin:$PATH"
if CLONE_FAIL=1 make vimdoc; then echo 'failed clone returned success' >&2; exit 1; fi
[ "$(cat doc/marker.txt)" = 'existing help' ]
if GENERATE_FAIL=1 make vimdoc; then echo 'failed generation returned success' >&2; exit 1; fi
[ "$(cat doc/marker.txt)" = 'existing help' ]
CLONE_FAIL=1 make vimdoc
[ ! -e doc/marker.txt ]
[ "$(cat doc/overlook-setup.txt)" = 'generated help' ]
[ "$(cat doc/tags)" = 'generated tags' ]
echo 'vimdoc failure and success cases passed'
