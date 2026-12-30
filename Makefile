.PHONY: test vimdoc deps

test: plenary.nvim
	sh tests/vimdoc.sh
	nvim --headless --noplugin -u tests/minimal_init.lua -c "PlenaryBustedDirectory tests/spec/ { minimal_init = './tests/minimal_init.lua' }"

vimdoc: .deps/mini.nvim/lua/mini/doc.lua
	sh scripts/generate-vimdoc.sh

plenary.nvim:
	git clone --depth 1 https://github.com/nvim-lua/plenary.nvim .deps/plenary.nvim || true

.deps/mini.nvim/lua/mini/doc.lua:
	git clone --depth 1 https://github.com/echasnovski/mini.nvim .deps/mini.nvim
	test -f $@
