-- Paradox OS — Neovim Base Configuration with Live Theme Sync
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
vim.opt.clipboard = "unnamedplus"
vim.opt.fillchars = { eob = " " }

local function sync_paradox_theme()
    local mode_file = vim.fn.expand("~/.config/paradox/theme-mode")
    local f = io.open(mode_file, "r")
    local mode = "dark"
    if f then
        local line = f:read("*l")
        f:close()
        if line and line:match("light") then mode = "light" end
    end
    vim.o.background = mode
    vim.cmd.colorscheme("paradox")
end

sync_paradox_theme()

vim.api.nvim_create_autocmd("Signal", {
    pattern = "SIGUSR1",
    callback = function()
        vim.schedule(sync_paradox_theme)
    end,
})

vim.opt.statusline = table.concat({
    "%#ParadoxMode# %{toupper(mode())} ",
    "%#StatusLine# %f %m%r",
    "%=",
    "%#ParadoxMuted# %{&filetype != '' ? &filetype : 'plain'}  ",
    "%#StatusLine# %l:%c  %p%% ",
})
