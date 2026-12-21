-- Width below which side panels and modals give way to a full-width layout (phone).
local NARROW_COLUMNS = 100
local NUMBERWIDTH_WIDE = 4
local NUMBERWIDTH_NARROW = 2
local TIMEOUT_WIDE = 300
local TIMEOUT_NARROW = 800

local M = { NARROW_COLUMNS = NARROW_COLUMNS }

function M.is_narrow()
  return vim.o.columns < NARROW_COLUMNS
end

local function set_numberwidth(value)
  if vim.o.numberwidth == value then return end
  vim.o.numberwidth = value
  -- A statuscolumn only shrinks when the option is set again or the line count changes.
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(win) then
      local statuscolumn = vim.wo[win].statuscolumn
      if statuscolumn ~= "" then
        vim.wo[win].statuscolumn = ""
        vim.wo[win].statuscolumn = statuscolumn
      end
    end
  end
end

function M.apply()
  local narrow = M.is_narrow()
  set_numberwidth(narrow and NUMBERWIDTH_NARROW or NUMBERWIDTH_WIDE)
  local timeoutlen = narrow and TIMEOUT_NARROW or TIMEOUT_WIDE
  if vim.o.timeoutlen ~= timeoutlen then vim.o.timeoutlen = timeoutlen end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("ScreenSize", { clear = true })
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = M.apply })
  M.apply()
end

return M
