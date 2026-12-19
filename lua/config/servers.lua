-- Language servers and Copilot are most of the memory an editing session uses, so the editor
-- opens ready to review and starts them when the work asks for them (docs/decisions.md, D-23):
-- code servers on the first insert in a source file, Tailwind when a class is being written, and
-- Copilot only by hand. The choice lasts for the Neovim session.
local M = { code = false, tailwind = false, copilot = false }

local CODE_SERVERS = { "vtsls", "ts_native", "biome", "lua_ls", "pyright" }
-- copilot.vim registers its server under this name.
local COPILOT_CLIENT = "GitHub Copilot"

local SOURCE_FILETYPES = {
  javascript = true, javascriptreact = true, typescript = true, typescriptreact = true,
  lua = true, python = true,
}
local MARKUP_FILETYPES = { javascriptreact = true, typescriptreact = true, html = true, css = true }
-- What a line looks like while Tailwind classes are written in it: class=, className, @apply, cn().
local CLASS_LINE_PATTERNS = { "class", "@apply", "cn%(" }

-- Set when the user switches the servers off: they are not started again behind their back.
local held_off = false

local function enable(names, on)
  require("lazy").load({ plugins = { "nvim-lspconfig" } })
  vim.lsp.enable(names, on)
  vim.cmd("redrawstatus!")
end

local function start_code()
  M.code = true
  enable(CODE_SERVERS, true)
end

local function start_tailwind()
  M.tailwind = true
  enable("tailwindcss", true)
end

local function stop_all()
  -- A polite shutdown of the native TypeScript server may never finish, which would keep its
  -- memory. It holds no state, so it is terminated right away.
  for _, client in ipairs(vim.lsp.get_clients({ name = "ts_native" })) do
    client:stop(true)
  end
  M.code, M.tailwind = false, false
  enable(CODE_SERVERS, false)
  enable("tailwindcss", false)
end

--- Code servers and Tailwind, by hand.
function M.toggle()
  held_off = M.code
  if M.code then stop_all() else start_code() end
  vim.notify("language servers " .. (M.code and "on" or "off"))
end

function M.toggle_copilot()
  M.copilot = not M.copilot
  vim.g.copilot_enabled = M.copilot and 1 or 0
  if M.copilot then
    require("lazy").load({ plugins = { "copilot.vim" } })
    -- The plugin starts its server on VimEnter, which already happened.
    vim.fn["copilot#Init"]()
  else
    for _, client in ipairs(vim.lsp.get_clients({ name = COPILOT_CLIENT })) do
      client:stop()
    end
  end
  vim.notify("Copilot " .. (M.copilot and "on" or "off"))
  vim.cmd("redrawstatus!")
end

local function writes_classes()
  if not MARKUP_FILETYPES[vim.bo.filetype] then return false end
  local line = vim.api.nvim_get_current_line()
  return vim.iter(CLASS_LINE_PATTERNS):any(function(pattern) return line:find(pattern) ~= nil end)
end

-- Scheduled: enabling a server fires FileType, which does not run from inside another autocmd.
local function start_what_the_edit_needs()
  if held_off or vim.bo.buftype ~= "" then return end
  if not M.code and SOURCE_FILETYPES[vim.bo.filetype] then vim.schedule(start_code) end
  if not M.tailwind and writes_classes() then vim.schedule(start_tailwind) end
end

function M.setup()
  -- InsertLeave catches what was pasted or typed faster than TextChangedI reports.
  vim.api.nvim_create_autocmd({ "InsertEnter", "TextChangedI", "InsertLeave" }, {
    group = vim.api.nvim_create_augroup("ServersOnDemand", { clear = true }),
    callback = start_what_the_edit_needs,
  })
  vim.keymap.set("n", "<leader>tl", M.toggle, { desc = "Toggle language servers" })
  vim.keymap.set("n", "<leader>tc", M.toggle_copilot, { desc = "Toggle Copilot" })
  vim.api.nvim_create_user_command("Eslint", function() require("config.eslint").run() end,
    { desc = "Check this file with the project's ESLint" })
end

return M
