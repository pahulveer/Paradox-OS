-- Paradox OS — Unified Moss-Dark & Chalk-Light Colorscheme
vim.cmd("hi clear")
if vim.fn.exists("syntax_on") == 1 then
    vim.cmd("syntax reset")
end
vim.g.colors_name = "paradox"

local is_light = (vim.o.background == "light")
local c = is_light and {
    bg       = "#F3F1EB",
    surface  = "#E8E5DC",
    elevated = "#DDD9CE",
    select   = "#D6D1C4",
    border   = "#CCC7BA",
    dim      = "#8C948F",
    muted    = "#5C6661",
    fg       = "#141917",
    accent   = "#35634E",
    danger   = "#B34C3B",
    moss     = "#35634E",
    gold     = "#8C6723",
    slate    = "#2F5E56",
    orchid   = "#664D7A",
    teal     = "#2B6359",
} or {
    bg       = "#0F1412",
    surface  = "#151C19",
    elevated = "#1C2420",
    select   = "#25302B",
    border   = "#25302B",
    dim      = "#5D6B64",
    muted    = "#86948D",
    fg       = "#ECEAE4",
    accent   = "#8FB89F",
    danger   = "#D47A6A",
    moss     = "#8FB89F",
    gold     = "#D6BA82",
    slate    = "#82A39B",
    orchid   = "#A896B8",
    teal     = "#7EB0A6",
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
hi("CursorLineNr",    { fg = c.accent, bg = c.surface, bold = true })
hi("ColorColumn",     { bg = c.surface })
hi("WinSeparator",    { fg = c.border, bg = c.bg })
hi("Visual",          { bg = c.select })
hi("Search",          { fg = c.bg, bg = c.fg })
hi("IncSearch",       { fg = c.bg, bg = c.accent, bold = true })
hi("CurSearch",       { fg = c.bg, bg = c.accent, bold = true })
hi("MatchParen",      { fg = c.accent, bg = c.elevated, bold = true })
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

hi("ParadoxMode",     { fg = c.bg, bg = c.accent, bold = true })
hi("ParadoxMuted",    { fg = c.muted, bg = c.surface })

hi("DiagnosticError", { fg = c.danger })
hi("DiagnosticWarn",  { fg = c.gold })
hi("DiagnosticInfo",  { fg = c.slate })
hi("DiagnosticHint",  { fg = c.moss })
hi("ErrorMsg",        { fg = c.danger, bold = true })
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
hi("PreProc",         { fg = c.accent })
hi("Type",            { fg = c.teal })
hi("Special",         { fg = c.accent })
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
hi("@tag",            { fg = c.accent })
