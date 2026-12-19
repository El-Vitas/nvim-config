-- mason installs the LSP servers; mason-lspconfig ensures they are there.
-- Both are loaded as dependencies of nvim-lspconfig (see lspconfig.lua), when a
-- server group is switched on: mason's PATH is set up before the first server starts.
return {
  {
    "williamboman/mason.nvim",
    cmd = "Mason",
    build = ":MasonUpdate",
    opts = { ui = { border = "rounded" } },
  },
  {
    "williamboman/mason-lspconfig.nvim",
    -- `lazy = true` is needed even though it is a dependency of lspconfig: a spec without
    -- a trigger is a root spec and lazy loads it at startup (~22 ms).
    lazy = true,
    dependencies = { "williamboman/mason.nvim" },
    opts = {
      ensure_installed = { "vtsls", "tailwindcss", "lua_ls" },
      -- On by default it would start every installed server, against `config.servers`.
      automatic_enable = false,
    },
  },
}
