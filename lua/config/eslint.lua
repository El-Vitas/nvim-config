-- ESLint on demand: it runs on the current file and exits, instead of staying resident as a
-- language server (docs/decisions.md, D-25).
local M = {}

local CONFIG_FILES = {
  "eslint.config.js", "eslint.config.mjs", "eslint.config.cjs", "eslint.config.ts",
  ".eslintrc.json", ".eslintrc.js", ".eslintrc.cjs",
}
-- ESLint exits with 1 when it finds problems; above that it could not run.
local LINT_PROBLEMS_EXIT = 1

local function notify(message, level)
  vim.notify("eslint: " .. message, level or vim.log.levels.INFO)
end

local function find_binary(folder)
  for dir in vim.fs.parents(folder .. "/.") do
    local binary = dir .. "/node_modules/.bin/eslint"
    if vim.fn.executable(binary) == 1 then return binary end
  end
end

local function to_quickfix_items(report)
  local items = {}
  for _, file in ipairs(report) do
    for _, problem in ipairs(file.messages) do
      local rule = problem.ruleId and (" (" .. problem.ruleId .. ")") or ""
      items[#items + 1] = {
        filename = file.filePath,
        lnum = problem.line or 1,
        col = problem.column or 1,
        type = problem.severity == 2 and "E" or "W",
        text = problem.message .. rule,
      }
    end
  end
  return items
end

local function show(result)
  local ok, report = pcall(vim.json.decode, result.stdout or "", { luanil = { object = true } })
  if result.code > LINT_PROBLEMS_EXIT or not ok then
    notify("could not run: " .. vim.trim(result.stderr or ""), vim.log.levels.ERROR)
    return
  end
  local items = to_quickfix_items(report)
  vim.fn.setqflist({}, " ", { title = "eslint", items = items })
  if #items == 0 then
    notify("no problems")
    return
  end
  vim.cmd("copen")
end

function M.run()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" or vim.bo.buftype ~= "" then return end
  local root = vim.fs.root(0, CONFIG_FILES)
  local binary = root and find_binary(root)
  if not binary then
    notify("this file has no ESLint set up in its project", vim.log.levels.WARN)
    return
  end
  notify(vim.bo.modified and "running on the saved version…" or "running…")
  vim.system({ binary, "--format", "json", file }, { cwd = root, text = true }, vim.schedule_wrap(show))
end

return M
