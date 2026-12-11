-- Paradox OS — Multi-World Universal Window, Titlebar & Layout Engine
local HOME = os.getenv("HOME")
local WINCTL = HOME .. "/.local/bin/paradox-winctl"
local HYPRBARS_SO = HOME .. "/.local/lib/hyprland/hyprbars.so"
local REALM_JSON = HOME .. "/.config/paradox/realm.json"

hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough")
hl.env("QML_IMPORT_PATH", HOME .. "/Paradox-OS/lib/paradox-ui/qml")
hl.env("QML2_IMPORT_PATH", HOME .. "/Paradox-OS/lib/paradox-ui/qml")
hl.env("LANG", "en_US.UTF-8")
hl.env("LC_CTYPE", "en_US.UTF-8")

local fcheck = io.open(HYPRBARS_SO, "r")
if fcheck then
    fcheck:close()
    hl.plugin.load(HYPRBARS_SO)
end

local function hex_to_rgb(hex, fallback)
    if not hex then return fallback end
    local clean = hex:gsub("#", "")
    if #clean ~= 6 then return fallback end
    return "rgb(" .. clean:lower() .. ")"
end

local function read_realm()
    local r = {
        id = "moss",
        floating = true,
        cardRadius = 12,
        borderWidth = 1,
        gapsIn = 6,
        gapsOut = 12,
        barHeight = 30,
        cursorTheme = "Adwaita",
        cursorSize = 24,
        rail = "#111715",
        surface = "#161E1B",
        stroke = "#222E29",
        fg = "#ECEAE4",
        accent = "#EFA27A",
        accentFg = "#0D1210",
        moss = "#8FB89F",
        danger = "#D47A6A",
    }
    local f = io.open(REALM_JSON, "r")
    if not f then return r end
    local raw = f:read("*a") or ""
    f:close()

    r.id = raw:match('"id"%s*:%s*"([^"]+)"') or r.id
    local fl = raw:match('"floating"%s*:%s*(true|false)')
    if fl ~= nil then r.floating = (fl == "true") end
    r.cardRadius  = tonumber(raw:match('"cardRadius"%s*:%s*(%d+)'))  or r.cardRadius
    r.borderWidth = tonumber(raw:match('"borderWidth"%s*:%s*(%d+)')) or r.borderWidth
    r.gapsIn      = tonumber(raw:match('"gapsIn"%s*:%s*(%d+)'))      or r.gapsIn
    r.gapsOut     = tonumber(raw:match('"gapsOut"%s*:%s*(%d+)'))     or r.gapsOut
    r.barHeight   = tonumber(raw:match('"barHeight"%s*:%s*(%d+)'))   or r.barHeight
    r.cursorTheme = raw:match('"cursorTheme"%s*:%s*"([^"]+)"') or r.cursorTheme
    r.cursorSize  = tonumber(raw:match('"cursorSize"%s*:%s*(%d+)'))  or r.cursorSize

    r.rail     = raw:match('"rail"%s*:%s*"(#[0-9a-fA-F]+)"')     or r.rail
    r.surface  = raw:match('"surface"%s*:%s*"(#[0-9a-fA-F]+)"')  or r.surface
    r.stroke   = raw:match('"stroke"%s*:%s*"(#[0-9a-fA-F]+)"')   or r.stroke
    r.fg       = raw:match('"fg"%s*:%s*"(#[0-9a-fA-F]+)"')       or r.fg
    r.accent   = raw:match('"accent"%s*:%s*"(#[0-9a-fA-F]+)"')   or r.accent
    r.accentFg = raw:match('"accentFg"%s*:%s*"(#[0-9a-fA-F]+)"') or r.accentFg
    r.moss     = raw:match('"moss"%s*:%s*"(#[0-9a-fA-F]+)"')     or r.moss
    r.danger   = raw:match('"danger"%s*:%s*"(#[0-9a-fA-F]+)"')   or r.danger
    return r
end

local rm = read_realm()
hl.env("XCURSOR_THEME", rm.cursorTheme)
hl.env("XCURSOR_SIZE", tostring(rm.cursorSize))
local bar_bg          = hex_to_rgb(rm.surface, "rgb(161e1b)")
local bar_fg          = hex_to_rgb(rm.fg, "rgb(eceae4)")
local border_active   = hex_to_rgb(rm.accent, "rgb(efa27a)")
local border_inactive = hex_to_rgb(rm.stroke, "rgb(222e29)")
local close_bg        = hex_to_rgb(rm.danger, "rgb(d47a6a)")
local close_fg        = hex_to_rgb(rm.accentFg, "rgb(0d1210)")
local max_bg          = hex_to_rgb(rm.moss, "rgb(8fb89f)")
local max_fg          = hex_to_rgb(rm.accentFg, "rgb(0d1210)")
local min_bg          = hex_to_rgb(rm.rail, "rgb(111715)")
local min_fg          = hex_to_rgb(rm.fg, "rgb(eceae4)")

hl.config({
    general = {
        border_size = rm.borderWidth,
        gaps_in = rm.gapsIn,
        gaps_out = rm.gapsOut,
        ["col.active_border"] = border_active,
        ["col.inactive_border"] = border_inactive,
        resize_on_border = true,
        extend_border_grab_area = 20,
        hover_icon_on_border = true,
        snap = { enabled = false },
    },
    decoration = {
        rounding = rm.cardRadius,
    },
    plugin = {
        hyprbars = {
            enabled = true,
            bar_height = rm.barHeight,
            bar_color = bar_bg,
            ["col.text"] = bar_fg,
            bar_text_size = 10,
            bar_text_font = "Manrope",
            bar_text_align = "left",
            bar_part_of_window = true,
            bar_precedence_over_border = true,
            bar_blur = false,
            bar_padding = 12,
            bar_button_padding = 8,
            on_double_click = WINCTL .. " expand",
        },
    },
})

if hl.plugin and hl.plugin.hyprbars then
    hl.plugin.hyprbars.add_button({
        bg_color = close_bg,
        fg_color = close_fg,
        size = 16,
        icon = "×",
        action = WINCTL .. " close",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = max_bg,
        fg_color = max_fg,
        size = 16,
        icon = "□",
        action = WINCTL .. " expand",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = min_bg,
        fg_color = min_fg,
        size = 16,
        icon = "–",
        action = WINCTL .. " minimize",
    })
end

hl.window_rule({
    name = "paradox-universal-titlebar",
    match = { class = "^.+$" },
    float = rm.floating,
    center = true,
    opaque = true,
    max_size = { "monitor_w*0.92", "monitor_h*0.84" },
    ["hyprbars:no_bar"] = false,
})

hl.window_rule({
    name = "paradox-utility-float",
    match = { class = "^(rift|Rift|pulse|Pulse|vault|Vault|odin|Odin|aether|Aether|scribe|Scribe|prism|Prism|folio|Folio|echo|Echo|paradox-tui|.*[Ss]wappy.*)$" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "paradox-popup-nobar",
    match = { class = "^$", title = "^$" },
    ["hyprbars:no_bar"] = true,
})

-- Graphical Anaconda Live Installer Window Framing
hl.window_rule({
    name = "paradox-anaconda-window",
    match = { class = "^(anaconda|liveinst|.*[Aa]naconda.*)$" },
    float = true,
    center = true,
    size = { 1080, 720 },
    ["hyprbars:no_bar"] = false,
})
