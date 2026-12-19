-- Test of the on-demand servers (lua/config/servers.lua) with the real keys and the full config.
-- Run it with tests/run.sh, which builds the temporary repo: app.ts in a plain project, and the
-- folders biome/, native/ and lint/ (the last one with a stand-in eslint binary).
local co
local function wait(ms)
  vim.defer_fn(function()
    local ok, err = coroutine.resume(co)
    if not ok then
      io.stdout:write("\nERROR " .. tostring(err) .. "\n")
      vim.cmd("cquit 2")
    end
  end, ms)
  coroutine.yield()
end
local function keys(k)
  vim.api.nvim_input(k)
  wait(400)
end

local ok_n, fail_n, out = 0, 0, {}
local function ck(cond, msg)
  if cond then ok_n = ok_n + 1 else fail_n = fail_n + 1; out[#out + 1] = "FAIL " .. msg end
end

local function client_names()
  local names = vim.tbl_map(function(c) return c.name end, vim.lsp.get_clients())
  table.sort(names)
  return table.concat(names, ",")
end
local function wait_until(predicate, tries)
  for _ = 1, tries or 50 do
    if predicate() then return true end
    wait(200)
  end
  return false
end
local function loaded(plugin) return require("lazy.core.config").plugins[plugin]._.loaded ~= nil end
local function formatters()
  return table.concat(vim.tbl_map(function(f) return f.name end, require("conform").list_formatters_to_run(0)), ",")
end
local function configured(bufname)
  vim.cmd.edit(bufname)
  local configured_for = require("conform").formatters_by_ft.typescript
  return table.concat(configured_for(vim.api.nvim_get_current_buf()), ",")
end

co = coroutine.create(function()
  vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy", modeline = false })
  vim.cmd.edit("app.ts"); wait(1500)

  ck(client_names() == "", "S1 opening a file starts no server: " .. client_names())
  ck(not loaded("copilot.vim") and not loaded("nvim-lspconfig"), "S2 neither Copilot nor lspconfig is loaded")

  local servers = require("config.servers")
  vim.cmd.edit("other.md"); wait(300)
  keys("i"); keys("<Esc>")
  ck(not servers.code, "S3 inserting in Markdown starts nothing")

  vim.cmd.edit("app.ts"); wait(300)
  keys("i")
  if vim.fn.executable("vtsls") == 1 then
    ck(wait_until(function()
      return vim.iter(vim.tbl_values(require("cmp").core.sources)):any(function(source)
        return source.name == "nvim_lsp" and source.source.client.name == "vtsls"
      end)
    end), "S13 the completion menu knows the server without leaving the first insert")
  end
  keys("<Esc>")
  ck(servers.code and not servers.tailwind, "S4 the first insert in a source file starts the code servers")
  if vim.fn.executable("vtsls") == 1 then
    ck(wait_until(function() return client_names():match("vtsls") end),
      "S5 vtsls in a project without native TypeScript: " .. client_names())
    ck(not client_names():match("ts_native"), "S6 and not the native server: " .. client_names())
  end

  keys(" tl")
  ck(wait_until(function() return client_names() == "" end), "S7 <leader>tl stops them: " .. client_names())
  keys("i"); keys("<Esc>")
  ck(not servers.code and client_names() == "", "S8 once switched off, inserting does not start them again")
  ck(not servers.copilot and not loaded("copilot.vim"), "S9 Copilot never starts by itself")
  keys(" tl")
  ck(servers.code, "S10 <leader>tl switches them on again")
  keys(" tl")

  -- Tailwind follows what is being written, and only until the servers are switched off.
  package.loaded["config.servers"] = nil
  local fresh = require("config.servers")
  fresh.setup()
  vim.cmd.edit("view.tsx"); wait(300)
  keys("oconst a = 1<Esc>")
  ck(not fresh.tailwind, "S11 an ordinary line does not start Tailwind")
  keys("o<lt>div className=<Esc>")
  ck(fresh.tailwind, "S12 writing a className does")
  vim.cmd("silent! undo | silent! undo")
  keys(" tl")

  local typescript = require("config.typescript")
  ck(typescript.native("app.ts") == nil, "S7 a project without TypeScript 7 has no native server")
  local install_dir, tsc = typescript.native(vim.fn.fnamemodify("native/src/a.ts", ":p"))
  ck(install_dir and install_dir:match("native$") and tsc:match("typescript%-7/bin/tsc$"),
    "S8 TypeScript 7 is found from a file of the project: " .. tostring(tsc))

  ck(configured("app.ts") == "prettier", "F1 without biome.json the formatter is prettier")
  ck(configured("biome/a.ts") == "biome", "F2 with biome.json the formatter is biome: " .. formatters())

  vim.cmd.edit("lint/a.ts")
  keys(":Eslint<CR>")
  ck(wait_until(function() return #vim.fn.getqflist() == 1 end), "E1 :Eslint lists what eslint found")
  local item = vim.fn.getqflist()[1] or {}
  ck(item.lnum == 2 and item.type == "E" and item.text == "no var (no-var)", "E2 with line, severity and rule")
  ck(client_names() == "", "E3 and no server was started: " .. client_names())

  out[#out + 1] = string.format("servers: ok=%d fail=%d", ok_n, fail_n)
  io.stdout:write("\n" .. table.concat(out, "\n") .. "\n")
  vim.cmd(fail_n == 0 and "qa!" or "cquit 1")
end)

vim.defer_fn(function() coroutine.resume(co) end, 500)
