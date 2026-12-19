-- A project that configures Biome is formatted with Biome; prettier would rewrite it.
local function web_formatter(bufnr)
  if vim.fs.root(bufnr, { "biome.json", "biome.jsonc" }) then return { "biome" } end
  return { "prettier" }
end

return {
  {
    "stevearc/conform.nvim",
    keys = {
      { "<leader>p", function() require("conform").format({ async = true, lsp_format = "fallback" }) end, desc = "Format" },
    },
    opts = {
      formatters_by_ft = {
        javascript = web_formatter,
        typescript = web_formatter,
        typescriptreact = web_formatter,
        javascriptreact = web_formatter,
        lua = { "stylua" },
      },
    },
  },
  {
    -- Pinned to v1: on 2026-11-16 `main` moves to v2, which rejects the v1
    -- options and the handlers API that review-mode uses for its marks. Migrating is
    -- a separate task (see docs/decisions.md, D-12).
    "petertriho/nvim-scrollbar",
    branch = "v1",
    opts = {}, -- defaults: cursor and diagnostics (review-mode adds the change marks)
  },
}
