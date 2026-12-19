-- Finds the native TypeScript (7 or newer) installed in a project. Its language server uses
-- far less memory than the Node one (docs/decisions.md, D-24).
local M = {}

local FIRST_NATIVE_MAJOR = 7
-- "typescript-7" is the alias used by projects that keep the old compiler as "typescript".
local PACKAGE_NAMES = { "typescript-7", "typescript" }

local function major_of(package_dir)
  local path = package_dir .. "/package.json"
  if not vim.uv.fs_stat(path) then return nil end
  local ok, manifest = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  end)
  return ok and tonumber(tostring(manifest.version):match("^%d+")) or nil
end

--- Starts the native language server. It exits with code 1 when it is stopped, which Neovim
--- reports as a crash, so that code counts as success only after Neovim asked it to stop.
--- @return vim.lsp.rpc.PublicClient
function M.start_server(tsc, dispatchers, cwd)
  local stopping = false
  local handlers = vim.tbl_extend("force", dispatchers, {
    on_exit = function(code, signal)
      dispatchers.on_exit(stopping and code == 1 and 0 or code, signal)
    end,
  })
  local rpc = vim.lsp.rpc.start({ "node", tsc, "--lsp", "--stdio" }, handlers, { cwd = cwd })
  local terminate, notify = rpc.terminate, rpc.notify
  rpc.terminate = function()
    stopping = true
    terminate()
  end
  rpc.notify = function(method, params)
    stopping = stopping or method == "exit"
    return notify(method, params)
  end
  return rpc
end

--- @param path string file or folder inside the project
--- @return string|nil install_dir folder whose node_modules has it
--- @return string|nil tsc launcher that also runs the language server
function M.native(path)
  for dir in vim.fs.parents(path) do
    for _, name in ipairs(PACKAGE_NAMES) do
      local package_dir = dir .. "/node_modules/" .. name
      local tsc = package_dir .. "/bin/tsc"
      if (major_of(package_dir) or 0) >= FIRST_NATIVE_MAJOR and vim.uv.fs_stat(tsc) then
        return dir, tsc
      end
    end
  end
end

return M
