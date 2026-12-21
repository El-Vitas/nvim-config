-- Herdr-core 0.1.23 answers that it supports in-band resize (DEC 2048) and then
-- drops the reports, so Neovim stops handling SIGWINCH and keeps drawing at the old
-- size. Why: docs/decisions.md#d-28
local screen = require("config.screen")

local POLL_MS = 100

local M = {}

local function sync_size(tty)
  local width, height = vim.uv.tty_get_winsize(tty)
  if type(width) ~= "number" or type(height) ~= "number" then return end
  if width <= 0 or height <= 0 then return end
  if vim.o.lines ~= height then vim.o.lines = height end
  if vim.o.columns ~= width then vim.o.columns = width end
  screen.apply()
end

function M.setup()
  if not vim.env.HC_TERMINAL_ID then return end
  local ok, tty = pcall(vim.uv.new_tty, 1, false)
  if not ok or not tty then return end
  local timer = assert(vim.uv.new_timer())
  timer:start(0, POLL_MS, vim.schedule_wrap(function() sync_size(tty) end))
end

return M
