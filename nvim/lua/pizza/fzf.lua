return {
   {
      "ibhagwan/fzf-lua",
      lazy = true,
      cmd = "FzfLua",
      dependencies = { "devicons" },
      opts = function()
         local actions = require("fzf-lua.actions")
         return {
            actions = {
               files = {
                  ["default"] = actions.file_edit,
                  ["ctrl-h"] = actions.file_split,
                  ["ctrl-v"] = actions.file_vsplit,
                  ["ctrl-q"] = actions.file_sel_to_qf,
                  ["alt-l"] = actions.file_sel_to_ll,
               },
            },
            defaults = {
               fzf_opts = {
                  ["--info"] = "hidden",
               },
            },
            git_icons = false,
            hls = {
               border = "FloatBorder",
               cursorLine = "LineNr",
               help_border = "FloatBorder",
               preview_border = "FloatBorder",
               preview_title = "Identifier",
               scrollborder_f = "LineNr",
               scrollfloat_f = "LineNr",
            },
            winopts = {
               border = "single",
               preview = {
                  border = "single",
                  scrollbar = "border",
               },
            },
         }
      end,
      keys = {
         { "<leader>fb", "<cmd>FzfLua buffers<cr>", desc = "Fuzzy find open buffers" },
         { "<leader>fc", "<cmd>FzfLua git_branches<cr>", desc = "Fuzzy find and check out a git branch" },
         { "<leader>fh", "<cmd>FzfLua help_tags<cr>", desc = "Fuzzy find keywords in Neovim help" },
         { "<leader>fk", "<cmd>FzfLua keymaps<cr>", desc = "Fuzzy find keymaps" },
         { "<leader>fo", "<cmd>FzfLua oldfiles<cr>", desc = "Fuzzy find recently opened files" },
         { "<leader>fr", "<cmd>FzfLua registers<cr>", desc = "Fuzzy find register contents" },
         { "<leader>t", "<cmd>FzfLua files<cr>", desc = "Fuzzy find files" },
         { "<leader>ff", "<cmd>FzfLua resume<cr>", desc = "Resume last picker" },
         { "<leader>gc", "<cmd>FzfLua grep_cword<cr>", desc = "Live grep for the current word" },
         {
            "<leader>gg",
            function()
               require("fzf-lua").live_grep_native({ rg_opts = "--hidden --glob=!.git/ --column --line-number --no-heading --color=always --smart-case --max-columns=4096 --max-columns-preview" })
            end,
            desc = "Live grep through the current project",
         },
         { "<leader>gp", "<cmd>FzfLua grep_last<cr>", desc = "Live grep for the previous pattern" },
         {
            "<leader>fd",
            function()
               require("fzf-lua").files({
                  cmd = [[git diff --name-only --diff-filter=d "$(git merge-base "$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || echo master)" HEAD).."]],
               })
            end,
            desc = "Fuzzy find files changed in this branch off the default branch",
         },
         {
            "<C-r>",
            "<cmd>FzfLua registers<cr>",
            mode = "i",
            desc = "Fuzzy find register contents",
         },
      },
   },
}
