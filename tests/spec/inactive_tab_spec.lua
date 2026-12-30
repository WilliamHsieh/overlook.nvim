local api = vim.api
local Window = require("overlook.window")

describe("inactive tab closure (OVN-35 and OVN-40)", function()
  for _, count in ipairs { 1, 2 } do
    it("closes an inactive tab with " .. count .. " peeks without stealing focus", function()
      Window.instances = {}
      local calls, hook_tab, hook_args = 0, nil, nil
      require("overlook").setup {
        on_stack_empty = function(...)
          calls = calls + 1
          hook_tab = api.nvim_get_current_tabpage()
          hook_args = select("#", ...)
        end,
      }
      vim.cmd.tabnew()
      local target_tab = api.nvim_get_current_tabpage()
      local host = api.nvim_get_current_win()
      local w = Window.current()
      local popups = {}
      for _ = 1, count do
        local buf = api.nvim_create_buf(false, true)
        api.nvim_buf_set_lines(buf, 0, -1, false, { "peek target" })
        popups[#popups + 1] = w:open_popup { target_bufnr = buf, lnum = 1, col = 1 }
      end
      vim.cmd.tabprevious()
      local active_tab = api.nvim_get_current_tabpage()
      local active_win = api.nvim_get_current_win()
      vim.cmd("tabclose " .. api.nvim_tabpage_get_number(target_tab))

      assert.is_false(api.nvim_tabpage_is_valid(target_tab))
      assert.is_false(api.nvim_win_is_valid(host))
      assert.are.equal(active_tab, api.nvim_get_current_tabpage())
      assert.are.equal(active_win, api.nvim_get_current_win())
      assert.are.equal(0, w.stack:size())
      assert.are.equal(count, #w.stack.trash)
      for _, popup in ipairs(popups) do
        assert.is_false(api.nvim_win_is_valid(popup.winid))
      end
      assert.are.equal(1, calls)
      assert.are.equal(active_tab, hook_tab)
      assert.are.equal(0, hook_args)
      require("overlook").setup {}
    end)
  end

  for _, count in ipairs { 1, 2 } do
    it("keeps focus when an earlier WinClosed listener removes a peek with " .. count .. " in the stack", function()
      Window.instances = {}
      local target
      local group = api.nvim_create_augroup("OverlookEarlierCloseTest", { clear = true })
      api.nvim_create_autocmd("WinClosed", {
        group = group,
        callback = function(args)
          if tonumber(args.match) == target and api.nvim_win_is_valid(target) then
            api.nvim_win_close(target, true)
          end
        end,
      })
      local calls = 0
      require("overlook").setup {
        on_stack_empty = function()
          calls = calls + 1
        end,
      }
      vim.cmd.tabnew()
      local target_tab = api.nvim_get_current_tabpage()
      local w = Window.current()
      for _ = 1, count do
        local buf = api.nvim_create_buf(false, true)
        api.nvim_buf_set_lines(buf, 0, -1, false, { "peek target" })
        target = w:open_popup({ target_bufnr = buf, lnum = 1, col = 1 }).winid
      end
      vim.cmd.tabprevious()
      local active_tab = api.nvim_get_current_tabpage()
      local active_win = api.nvim_get_current_win()
      api.nvim_exec_autocmds("WinClosed", { pattern = tostring(target) })
      assert.is_false(api.nvim_win_is_valid(target))
      assert.are.equal(active_tab, api.nvim_get_current_tabpage())
      assert.are.equal(active_win, api.nvim_get_current_win())
      assert.are.equal(count - 1, w.stack:size())
      assert.are.equal(1, #w.stack.trash)
      assert.are.equal(count == 1 and 1 or 0, calls)
      api.nvim_del_augroup_by_id(group)
      vim.cmd("tabclose " .. api.nvim_tabpage_get_number(target_tab))
      require("overlook").setup {}
    end)
  end
end)
