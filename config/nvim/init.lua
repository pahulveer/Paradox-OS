-- Paradox OS — Neovim Base Configuration
vim.opt.termguicolors = true
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.signcolumn = "yes"
vim.opt.scrolloff = 6
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.smartindent = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.updatetime = 250
vim.opt.laststatus = 3
vim.opt.showmode = false
vim.opt.clipboard = "unnamedplus" -- Syncs directly with wl-clipboard & Super+V cliphist
vim.opt.fillchars = { eob = " " }

vim.cmd.colorscheme("paradox")

-- Minimal Void/Bone statusline
vim.opt.statusline = table.concat({
    "%#ParadoxMode# %{toupper(mode())} ",
    "%#StatusLine# %f %m%r",
    "%=",
    "%#ParadoxMuted# %{&filetype != '' ? &filetype : 'plain'}  ",
    "%#StatusLine# %l:%c  %p%% ",
})
