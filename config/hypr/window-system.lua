-- Paradox OS — Universal Window Framing, Titlebars & Graphics Environment
-- Applies automatically to ALL current and future apps (RPM, Flatpak, Qt, GTK, Electron, native).
local HOME = os.getenv("HOME")
local WINCTL = HOME .. "/.local/bin/paradox-winctl"
local HYPRBARS_SO = HOME .. "/.local/lib/hyprland/hyprbars.so"

-- 1. Universal Graphics & QML Module Environment (NO broken MSAA override on SVGA3D)
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough")
hl.env("QML_IMPORT_PATH", HOME .. "/Paradox-OS/lib/paradox-ui/qml")
hl.env("QML2_IMPORT_PATH", HOME .. "/Paradox-OS/lib/paradox-ui/qml")
hl.env("LANG", "en_US.UTF-8")
hl.env("LC_CTYPE", "en_US.UTF-8")

-- 2. Declaratively load hyprbars BEFORE config/rules so reloads NEVER unload it
local fcheck = io.open(HYPRBARS_SO, "r")
if fcheck then
    fcheck:close()
    hl.plugin.load(HYPRBARS_SO)
end

-- 3. Sync colors live with ~/.config/paradox/theme-mode
local function paradox_is_light()
    local f = io.open(HOME .. "/.config/paradox/theme-mode", "r")
    if not f then return false end
    local line = f:read("*l") or ""
    f:close()
    return line:match("light") ~= nil
end

local p = paradox_is_light() and {
    bar_bg          = "rgb(e8e5dc)",
    bar_fg          = "rgb(141917)",
    border_active   = "rgb(35634e)",
    border_inactive = "rgb(ccc7ba)",
    close_bg        = "rgb(b34c3b)",
    close_fg        = "rgb(f3f1eb)",
    max_bg          = "rgb(35634e)",
    max_fg          = "rgb(f3f1eb)",
    min_bg          = "rgb(d6d1c4)",
    min_fg          = "rgb(141917)",
} or {
    bar_bg          = "rgb(151c19)",
    bar_fg          = "rgb(eceae4)",
    border_active   = "rgb(8fb89f)",
    border_inactive = "rgb(25302b)",
    close_bg        = "rgb(d47a6a)",
    close_fg        = "rgb(0f1412)",
    max_bg          = "rgb(8fb89f)",
    max_fg          = "rgb(0f1412)",
    min_bg          = "rgb(25302b)",
    min_fg          = "rgb(eceae4)",
}

-- 4. Windows 11 Framing, Border Resize & Hyprbars Config
hl.config({
    general = {
        border_size = 1,
        ["col.active_border"] = p.border_active,
        ["col.inactive_border"] = p.border_inactive,
        resize_on_border = true,
        extend_border_grab_area = 20,
        hover_icon_on_border = true,
        snap = { enabled = false },
    },
    plugin = {
        hyprbars = {
            enabled = true,
            bar_height = 30,
            bar_color = p.bar_bg,
            ["col.text"] = p.bar_fg,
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

-- Buttons render right-to-left in the top-right corner: [ – ] [ □ ] [ × ]
if hl.plugin and hl.plugin.hyprbars then
    hl.plugin.hyprbars.add_button({
        bg_color = p.close_bg,
        fg_color = p.close_fg,
        size = 16,
        icon = "×",
        action = WINCTL .. " close",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = p.max_bg,
        fg_color = p.max_fg,
        size = 16,
        icon = "□",
        action = WINCTL .. " expand",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = p.min_bg,
        fg_color = p.min_fg,
        size = 16,
        icon = "–",
        action = WINCTL .. " minimize",
    })
end

-- 5. SINGLE UNIVERSAL RULE FOR EVERY APP ON PARADOX OS
-- Every app floats centered, stays below the top bar, and ALWAYS gets a hyprbars titlebar.
hl.window_rule({
    name = "paradox-universal-titlebar",
    match = { class = "^.+$" },
    float = true,
    center = true,
    opaque = true,
    max_size = { "monitor_w*0.92", "monitor_h*0.84" },
    ["hyprbars:no_bar"] = false,
})

-- Exclude only empty/unnamed transient popups & menus from getting titlebars
hl.window_rule({
    name = "paradox-popup-nobar",
    match = { class = "^$", title = "^$" },
    ["hyprbars:no_bar"] = true,
})
