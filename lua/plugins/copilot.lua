return {
  {
    "github/copilot.vim",
    -- Loaded by `config.servers` (<leader>tc) or `:Copilot`: its server is hundreds of MB (D-23).
    lazy = true,
    cmd = "Copilot",
    -- The variables go in `init` (BEFORE the plugin loads): `plugin/copilot.vim`
    -- maps <Tab> at load time if `copilot_no_tab_map` does not exist yet.
    -- Defining them in `config` was too late and left that <Tab> mapped globally.
    init = function()
      vim.g.copilot_no_tab_map = true
      vim.g.copilot_assume_mapped = true
      -- Runs the server bundled with the plugin: no `npm exec` process nor registry lookup.
      vim.g.copilot_version = false
      -- Copilot sends the text of every open buffer to GitHub. Secret files
      -- do not leave the machine: `.env` by filetype (keeps copilot's
      -- defaults for the rest) and keys/credentials by name.
      vim.g.copilot_filetypes = { env = false, dotenv = false }
      vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
        group = vim.api.nvim_create_augroup("UserCopilotSecrets", { clear = true }),
        pattern = { ".env", ".env.*", "*.env", "*.pem", "*.key", "*.p12", "*.pfx", "id_rsa*", "id_ed25519*",
          ".npmrc", ".pypirc", ".netrc", "credentials", "*.kdbx" },
        callback = function(a) vim.b[a.buf].copilot_enabled = false end,
      })
    end,
    config = function()
      -- Accept suggestion with Ctrl + j
      vim.keymap.set("i", "<C-j>", 'copilot#Accept("\\<CR>")', {
        expr = true,
        replace_keycodes = false,
        silent = true,
        desc = "Copilot: accept suggestion",
      })
    end,
  },
}
