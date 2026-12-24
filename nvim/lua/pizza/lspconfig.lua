local augroup = vim.api.nvim_create_augroup
local autocmd = vim.api.nvim_create_autocmd

vim.lsp.config("*", {
   capabilities = vim.lsp.protocol.make_client_capabilities(),
})

autocmd("LspAttach", {
   group = augroup("pizza.lsp", {}),
   callback = function(args)
      local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
      vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = args.buf, desc = "Go to symbol definition" })
      vim.keymap.set("n", "gr", vim.lsp.buf.references, { buffer = args.buf, desc = "Find references to symbol" })
      vim.keymap.set("n", "<leader>cr", vim.lsp.buf.rename, { buffer = args.buf, desc = "Rename symbol" })
      vim.keymap.set("n", "<leader>ca", function()
         vim.lsp.buf.code_action({ apply = true })
      end, { buffer = args.buf, desc = "Apply Code Action" })
      vim.keymap.set("n", "<leader>fs", function()
         require("fzf-lua").lsp_document_symbols()
      end, { buffer = args.buf, desc = "Fuzzy find symbols in the current document" })

      if client:supports_method("textDocument/hover", args.buf) then
         vim.keymap.set("n", "K", function()
            vim.lsp.buf.hover({ border = "single" })
         end, { buffer = args.buf, desc = "Hover documentation under cursor" })
      end

      if client:supports_method("textDocument/signatureHelp", args.buf) then
         vim.keymap.set("i", "<C-k>", function()
            vim.lsp.buf.signature_help({ border = "single" })
         end, { buffer = args.buf, desc = "Show function signature inline" })
      end
   end,
})

return {
   {
      "neovim/nvim-lspconfig",
      event = { "BufReadPost", "BufWritePost", "BufNewFile" },
      keys = {
         { "<leader>nl", "<cmd>LspInfo<cr>", desc = "LSP Info" },
      },
      config = function()
         -- Preferred servers. Their settings live in after/lsp/<name>.lua.
         -- Nothing installs them: each one starts only on machines where its
         -- command is on PATH (via mise, a project, or :Mason).
         local preferred = { "basedpyright", "bashls", "lua_ls", "ts_ls" }
         for _, name in ipairs(preferred) do
            local cmd = vim.lsp.config[name] and vim.lsp.config[name].cmd
            if type(cmd) == "table" and vim.fn.executable(cmd[1]) == 1 then
               vim.lsp.enable(name)
            end
         end
      end
   },
   {
      "mason-org/mason.nvim",
      keys = {
         { "<leader>nm", "<cmd>Mason<cr>", desc = "Mason" },
      },
      opts = {
         pip = {
            upgrade_pip = true,
         },
         ui = {
            border = "single",
         },
      },
   },
   {
      "mason-org/mason-lspconfig.nvim",
      event = { "BufReadPost", "BufWritePost", "BufNewFile" },
      dependencies = {
         "neovim/nvim-lspconfig",
         "mason-org/mason.nvim",
      },
      opts = {
         automatic_enable = {
            exclude = { "stylua" },
         },
         -- Servers are installed by hand with :Mason, never automatically.
         ensure_installed = {},
      },
   },
}
