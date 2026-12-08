-- Paradox OS — Dual-Mode Void/Bone & Chalk/Light Colorscheme
vim.cmd("hi clear")
if vim.fn.exists("syntax_on") == 1 then
    vim.cmd("syntax reset")
end
vim.g.colors_name = "paradox"

local is_light = (vim.o.background == "light")
local c = is_light and {
    bg       = "#F4F2EC",
    surface  = "#EAE7DF",
    elevated = "#DFDBD0",
    select   = "#D8D4C8",
    border   = "#D0CCC0",
    dim      = "#8E929C",
    muted    = "#646873",
    fg       = "#14161B",
    coral    = "#E25029",
    moss     = "#3D7354",
    gold     = "#9C6D24",
    slate    = "#355C85",
    orchid   = "#6F4D82",
    teal     = "#34706B",
} or {
    bg       = "#0C0D10",
    surface  = "#14161B",
    elevated = "#1B1E25",
    select   = "#222630",
    border   = "#262A34",
    dim      = "#525661",
    muted    = "#7E828C",
    fg       = "#ECEAE4",
    coral    = "#FF643B",
    moss     = "#8FB89F",
    gold     = "#D9B97E",
    slate    = "#7C98B6",
    orchid   = "#A68CB5",
    teal     = "#7FA8A3",
}

local function hi(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
end

hi("Normal",          { fg = c.fg, bg = c.bg })
hi("NormalNC",        { fg = c.fg, bg = c.bg })
hi("NormalFloat",     { fg = c.fg, bg = c.surface })
hi("FloatBorder",     { fg = c.border, bg = c.surface })
hi("FloatTitle",      { fg = c.fg, bg = c.surface, bold = true })
hi("SignColumn",      { fg = c.dim, bg = c.bg })
hi("LineNr",          { fg = c.dim, bg = c.bg })
hi("CursorLine",      { bg = c.surface })
hi("CursorLineNr",    { fg = c.coral, bg = c.surface, bold = true })
hi("ColorColumn",     { bg = c.surface })
hi("WinSeparator",    { fg = c.border, bg = c.bg })
hi("Visual",          { bg = c.select })
hi("Search",          { fg = c.bg, bg = c.fg })
hi("IncSearch",       { fg = c.bg, bg = c.coral, bold = true })
hi("CurSearch",       { fg = c.bg, bg = c.coral, bold = true })
hi("MatchParen",      { fg = c.coral, bg = c.elevated, bold = true })
hi("Pmenu",           { fg = c.fg, bg = c.surface })
hi("PmenuSel",        { fg = c.bg, bg = c.fg, bold = true })
hi("PmenuSbar",       { bg = c.surface })
hi("PmenuThumb",      { bg = c.border })
hi("StatusLine",      { fg = c.fg, bg = c.surface })
hi("StatusLineNC",    { fg = c.muted, bg = c.bg })
hi("TabLine",         { fg = c.muted, bg = c.bg })
hi("TabLineSel",      { fg = c.fg, bg = c.surface, bold = true })
hi("TabLineFill",     { bg = c.bg })
hi("EndOfBuffer",     { fg = c.bg })
hi("NonText",         { fg = c.border })
hi("Directory",       { fg = c.slate, bold = true })
hi("Title",           { fg = c.fg, bold = true })

hi("ParadoxMode",     { fg = c.bg, bg = c.coral, bold = true })
hi("ParadoxMuted",    { fg = c.muted, bg = c.surface })

hi("DiagnosticError", { fg = c.coral })
hi("DiagnosticWarn",  { fg = c.gold })
hi("DiagnosticInfo",  { fg = c.slate })
hi("DiagnosticHint",  { fg = c.moss })
hi("ErrorMsg",        { fg = c.coral, bold = true })
hi("WarningMsg",      { fg = c.gold })

hi("Comment",         { fg = c.dim, italic = true })
hi("Constant",        { fg = c.gold })
hi("String",          { fg = c.moss })
hi("Character",       { fg = c.moss })
hi("Number",          { fg = c.gold })
hi("Boolean",         { fg = c.gold })
hi("Identifier",      { fg = c.fg })
hi("Function",        { fg = c.slate })
hi("Statement",       { fg = c.orchid })
hi("Keyword",         { fg = c.orchid })
hi("Conditional",     { fg = c.orchid })
hi("Repeat",          { fg = c.orchid })
hi("Operator",        { fg = c.muted })
hi("PreProc",         { fg = c.coral })
hi("Type",            { fg = c.teal })
hi("Special",         { fg = c.coral })
hi("Delimiter",       { fg = c.muted })

hi("@variable",       { fg = c.fg })
hi("@property",       { fg = c.fg })
hi("@function",       { fg = c.slate })
hi("@keyword",        { fg = c.orchid })
hi("@string",         { fg = c.moss })
hi("@type",           { fg = c.teal })
hi("@number",         { fg = c.gold })
hi("@comment",        { fg = c.dim, italic = true })
hi("@punctuation",    { fg = c.muted })
hi("@tag",            { fg = c.coral })
