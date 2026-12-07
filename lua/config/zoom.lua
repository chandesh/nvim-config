-- ~/.config/nvim/lua/config/zoom.lua
-- =============================================================================
-- Zoom (<leader>sm) with winbar breadcrumbs
-- =============================================================================
-- Snacks.zen.zoom() shows the buffer in a floating overlay. lualine skips
-- popup windows when rendering 'winbar', and Neovim never applies the global
-- 'winbar' to floats (:h 'winbar'), so the nvim-navic breadcrumbs vanish while
-- zoomed. Set the float's window-local winbar ourselves and keep it in sync.
-- Loaded lazily on first <leader>sm.
-- =============================================================================

local M = {}

local augroup = vim.api.nvim_create_augroup('ZoomWinbar', { clear = true })

-- Render lualine's winbar (navic breadcrumbs) inside the given window.
local function render(win)
  if not vim.api.nvim_win_is_valid(win) then return end

  local ok, lualine = pcall(require, 'lualine')
  if not ok then return end

  local bar = vim.api.nvim_win_call(win, lualine.winbar)
  if bar ~= nil then
    -- Window-local: the only form Neovim honors for floating windows.
    vim.wo[win].winbar = bar
  end
end

function M.toggle()
  -- No border: the global border adds 2 rows on top of zen's full-height
  -- calculation, which pushes the float over the last screen row and hides
  -- the global lualine statusline. `zoom` nests its own window config.
  local win = require('snacks').zen.zoom({ zoom = { win = { border = 'none' } } })

  -- Toggling zoom off returns nil; drop the refresh hooks with the window.
  if not (win and win.win and vim.api.nvim_win_is_valid(win.win)) then
    vim.api.nvim_clear_autocmds({ group = augroup })
    return
  end

  local target = win.win
  render(target)

  vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI', 'CursorHold' }, {
    group = augroup,
    buffer = vim.api.nvim_win_get_buf(target),
    callback = function() render(target) end,
  })

  -- Covers both toggle-off and Snacks' auto-close when focus leaves the float.
  vim.api.nvim_create_autocmd('WinClosed', {
    group = augroup,
    pattern = tostring(target),
    once = true,
    callback = function() vim.api.nvim_clear_autocmds({ group = augroup }) end,
  })
end

return M
