-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

vim.opt.number = true
vim.opt.relativenumber = true  -- optional: shows relative line numbers, great for motions like 5j
vim.opt.autowriteall = true    -- auto-save when switching buffers, quitting, etc.
vim.opt.clipboard = "unnamedplus"  -- sync yank/paste with system clipboard
vim.opt.autoread = true            -- auto-reload files changed outside of nvim
vim.g.mapleader = " "

-- Auto-cd to the git root of the opened file (or the file's directory if not in a repo)
vim.api.nvim_create_autocmd("BufEnter", {
  callback = function()
    local buf = vim.api.nvim_buf_get_name(0)
    if buf == "" or vim.bo.buftype ~= "" then return end
    local dir = vim.fn.fnamemodify(buf, ":p:h")
    local git_root = vim.fs.root(0, ".git")
    vim.cmd.cd(git_root or dir)
  end,
})

-- Auto-reload files changed externally (git branch switch, other editors, etc.)
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
  command = "silent! checktime",
})

-- Auto-save: write all files when focus is lost or you leave a buffer
vim.api.nvim_create_autocmd({ "FocusLost", "BufLeave" }, {
  pattern = "*",
  command = "silent! wall",
})

-- Quit all with Ctrl+Q (like closing a window in VS Code)
vim.keymap.set({ "n", "v", "i" }, "<C-q>", "<cmd>qa<CR>", { desc = "Quit Neovim" })

require("lazy").setup({
  -- File tree (like VS Code sidebar)
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("nvim-tree").setup()
      vim.keymap.set("n", "<C-b>", ":NvimTreeToggle<CR>")  -- Ctrl+B like VS Code
    end,
  },

  -- Fuzzy finder (like Ctrl+P in VS Code)
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      local builtin = require("telescope.builtin")
      vim.keymap.set("n", "<C-p>", builtin.find_files)      -- Ctrl+P: find files
      vim.keymap.set("n", "<leader>fg", builtin.live_grep)   -- Space+fg: search in files (grep)
      vim.keymap.set("n", "<leader>ds", builtin.lsp_document_symbols)  -- Space+ds: search symbols in file (like Cmd+Shift+O)
    end,
  },
  -- Treesitter (rich syntax highlighting)
  {
    "nvim-treesitter/nvim-treesitter",
     build = ":TSUpdate",
     config = function()
       -- Auto-install parsers on startup (new API: ensure_installed doesn't exist)
       local installed = require("nvim-treesitter").get_installed()
       local wanted = { "python", "lua", "json", "yaml", "bash", "javascript", "go" }
       local to_install = vim.tbl_filter(function(lang)
         return not vim.tbl_contains(installed, lang)
       end, wanted)
       if #to_install > 0 then
         require("nvim-treesitter").install(to_install)
       end

       -- Enable treesitter highlighting for all buffers that have a parser
       vim.api.nvim_create_autocmd("FileType", {
         callback = function()
           pcall(vim.treesitter.start)
         end,
       })
     end,
   },
  -- Theme
	-- {
	--   "catppuccin/nvim",
	--   name = "catppuccin",
	--   priority = 1000,
	--   config = function()
	--     vim.cmd.colorscheme("catppuccin-mocha")
	--   end,
	-- },
	{
		"folke/tokyonight.nvim",
		priority = 1000,
		config = function()
		vim.cmd.colorscheme("tokyonight-moon")
		end,
	},
  --{
   -- "projekt0n/github-nvim-theme",
   -- priority = 1000,
    --config = function()
     -- vim.cmd.colorscheme("github_dark")
    --end,
  --},
	{
	  "numToStr/Comment.nvim",
	  config = function()
	    require("Comment").setup()
	  end,
	},
	{
	  "lewis6991/gitsigns.nvim",
	  config = function()
	    require("gitsigns").setup({
	      on_attach = function(bufnr)
	        local gs = require("gitsigns")
	        vim.keymap.set("n", "]c", gs.next_hunk)           -- jump to next change
	        vim.keymap.set("n", "[c", gs.prev_hunk)           -- jump to prev change
        vim.keymap.set("n", "<leader>hp", gs.preview_hunk)  -- preview the diff
        vim.keymap.set("n", "<leader>hr", gs.reset_hunk)    -- revert the change
        vim.keymap.set("n", "<leader>bl", function() gs.blame_line({ full = true }) end, { buffer = bufnr })  -- git blame current line
        vim.keymap.set("n", "<leader>bf", function() gs.blame() end, { buffer = bufnr })                   -- full file blame view
        vim.keymap.set("n", "<leader>bo", function()                                                        -- open blame commit in GitHub
          local line = vim.fn.line(".")
          local file = vim.fn.expand("%:p")
          local hash = vim.fn.system("git blame -l -L " .. line .. "," .. line .. " -- " .. file):match("^(%x+)")
          if not hash or hash:match("^0+$") then
            vim.notify("No commit to open (uncommitted change)", vim.log.levels.WARN)
            return
          end
          local remote = vim.fn.system("git remote get-url origin"):gsub("%s+$", "")
          local url = remote:gsub("git@github%.com:", "https://github.com/"):gsub("%.git$", "")
          local commit_url = url .. "/commit/" .. hash
          vim.fn.setreg("+", commit_url)
          vim.notify("Copied to clipboard: " .. commit_url)
        end, { buffer = bufnr })
	      end,
	    })
	  end,
	},
	{
	  "lewis6991/satellite.nvim",
	  config = function()
	    require("satellite").setup()
	  end,
	},
	{
	  "NeogitOrg/neogit",
	  dependencies = { "nvim-lua/plenary.nvim", "sindrets/diffview.nvim" },
	  config = function()
	    require("neogit").setup()
	    vim.keymap.set("n", "<leader>gg", ":Neogit<CR>")  -- Space+gg: open git panel
	  end,
	},
	{
	  "akinsho/bufferline.nvim",
	  dependencies = { "nvim-tree/nvim-web-devicons" },
	  config = function()
	    require("bufferline").setup()
	    vim.keymap.set("n", "<Tab>", ":BufferLineCycleNext<CR>")      -- Tab: next tab
	    vim.keymap.set("n", "<S-Tab>", ":BufferLineCyclePrev<CR>")    -- Shift+Tab: prev tab
	    vim.keymap.set("n", "<leader>x", ":bd<CR>")                   -- Space+x: close tab
	  end,
	},
	-- AI code completion (inline ghost text, Tab to accept)
	{
	  "supermaven-inc/supermaven-nvim",
	  config = function()
	    require("supermaven-nvim").setup({
	      keymaps = {
	        accept_suggestion = "<Tab>",
	        clear_suggestion = "<C-]>",
	        accept_word = "<C-j>",
	      },
	      log_level = "off",
	    })
	  end,
	},
	-- LSP support (mason installs servers, vim.lsp.config configures them)
	{ "williamboman/mason.nvim", config = function() require("mason").setup() end },
	{ "williamboman/mason-lspconfig.nvim",
	  dependencies = { "williamboman/mason.nvim", "neovim/nvim-lspconfig" },
	  config = function()
	    require("mason-lspconfig").setup({
	      ensure_installed = { "pyright" },  -- auto-install Python LSP
	    })
	  end,
	},
	{ "neovim/nvim-lspconfig",
	  config = function()
	    vim.lsp.config('pyright', {})
	    vim.lsp.enable('pyright')

	    vim.api.nvim_create_autocmd('LspAttach', {
	      callback = function(args)
	        local opts = { buffer = args.buf }
	        vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)         -- jump to definition
	        vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)         -- find references
	        vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)               -- hover docs
	        vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)     -- rename symbol
	        vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts) -- code actions
	      end,
	    })
	  end,
	},
})
