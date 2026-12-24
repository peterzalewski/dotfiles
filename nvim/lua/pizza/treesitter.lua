return {
   {
      "nvim-treesitter/nvim-treesitter",
      name = "treesitter",
      -- The config uses the master-branch API (nvim-treesitter.configs); the
      -- default branch is now main, a rewrite without it.
      branch = "master",
      build = ":TSUpdate",
      version = false,
      lazy = false,
      opts = {
         incremental_selection = {
            enable = true,
            keymaps = {
               init_selection = "<Space><Space>",
               node_incremental = "<Space>",
               scope_incremental = "<Tab>",
               node_decremental = "<C-Space>",
            },
         },
         -- Parsers are installed on demand with :TSInstall <language>, never
         -- automatically. The usual set: bash go html json lua python rust yaml
         ensure_installed = {},
         auto_install = false,
      },
      config = function(_, opts)
         require("nvim-treesitter.configs").setup(opts)

         vim.api.nvim_create_autocmd("FileType", {
            callback = function(args)
               pcall(vim.treesitter.start, args.buf)
            end,
         })
      end,
   },
}
