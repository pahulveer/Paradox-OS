hl.monitor({ output = "", mode = "1920x1080@60", position = "auto", scale = 1.5 })

-- Software rasterizer required for VMware vmwgfx Wayland stability
hl.env("XWAYLAND_NO_GLAMOR", "1")
hl.env("QT_QUICK_BACKEND", "software")
hl.env("QS_ICON_THEME", "Papirus-Dark")
hl.env("LANG", "en_US.UTF-8")
hl.env("LC_ALL", "en_US.UTF-8")

hl.config({
    cursor = {
        no_hardware_cursors = 1,
    },
    debug = {
        vfr = true,
        -- VMware SVGA + software GL cannot do partial buffer swaps correctly; the
        -- damaged region is swapped in but stale scanlines outside it are not
        -- overwritten, which shows up as horizontal streaks behind a window being
        -- dragged. 0 = tracking off, i.e. damage the whole output every frame.
        damage_tracking = 0,
    },
    -- Paradox OS — Snappy Bezier Curves & Rendering Optimization
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        animate_manual_resizes = false,
        animate_mouse_windowdragging = false,
        disable_hyprland_guiutils_check = true,
        allow_session_lock_restore = true,
    },
    general = {
        gaps_in = 6,
        gaps_out = { top = 8, right = 10, bottom = 8, left = 64 },
        border_size = 1,
    },
    decoration = {
        rounding = 16,
        shadow = { enabled = false },
        blur = {
            enabled = false,
            passes = 2,
            size = 5,
            new_optimizations = true,
        },
    },
    animations = {
        enabled = true,
        bezier = {
            "paradoxSnap, 0.22, 1.0, 0.36, 1.0",
            "paradoxGlide, 0.16, 1.0, 0.30, 1.0",
            "paradoxOut, 0.33, 1.0, 0.68, 1.0",
        },
        animation = {
            "windows, 1, 3.2, paradoxSnap, popin 88%",
            "windowsOut, 1, 2.4, paradoxOut, popin 92%",
            "border, 1, 3, default",
            "fade, 1, 2.5, paradoxGlide",
            "workspaces, 1, 3.2, paradoxGlide, slide",
            "layers, 1, 2.6, paradoxSnap, fade",
        },
    },
})

hl.layer_rule({
    match = { namespace = "^paradox:.*$" },
    blur = true,
    ignore_alpha = 0.15,
})

-- Core Apps & Window Management
hl.bind("ALT + Return", hl.dsp.exec_cmd("foot"))
hl.bind("SUPER + C", hl.dsp.window.close())
hl.bind("ALT + SHIFT + Q", hl.dsp.exit())

-- Workspaces 1..4 Switch & Window Move
for i = 1, 4 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Paradox OS UI & Workflow Keybinds
hl.bind("SUPER + Space", hl.dsp.exec_cmd("qs ipc call launcher toggle"))
hl.bind("ALT + Space", hl.dsp.exec_cmd("qs ipc call launcher toggle"))
hl.bind("SUPER + W", hl.dsp.exec_cmd("qs ipc call spaces toggle"))
hl.bind("SUPER + A", hl.dsp.exec_cmd("qs ipc call controlcenter toggle"))
hl.bind("ALT + C", hl.dsp.exec_cmd("qs ipc call controlcenter toggle"))
hl.bind("ALT + E", hl.dsp.exec_cmd("qs ipc call wheel toggle"))
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("qs ipc call wheel toggle"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("qs ipc call notifications toggle"))
hl.bind("SUPER + Comma", hl.dsp.exec_cmd("qs ipc call settings toggle"))
hl.bind("SUPER + X", hl.dsp.exec_cmd("qs ipc call session toggle"))
hl.bind("SUPER + L", hl.dsp.exec_cmd("qs ipc call paradox lock"))
hl.bind("SUPER + G", hl.dsp.exec_cmd("qs ipc call paradox togglePlayMode"))
hl.bind("ALT + G", hl.dsp.exec_cmd("qs ipc call paradox togglePlayMode"))
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd("qs ipc call paradox captureRegion"))

-- Backend daemons (clipboard history, portals env, polkit agent, shell)
hl.on("hyprland.start", function()
    hl.exec_cmd("vmtoolsd -n vmusr")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("/usr/libexec/hyprpolkitagent || /usr/libexec/kf6/polkit-kde-authentication-agent-1 || lxqt-policykit-agent")
    hl.exec_cmd("quickshell")
    -- Lock with Paradox PAM WlSessionLock immediately after boot
    hl.exec_cmd("sh -c 'for i in 1 2 3 4 5; do qs ipc call paradox lock && break; sleep 0.5; done'")
end)

-- Paradox OS unified GTK & Qt app theming
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- Expose Flatpak & Bottles Windows shortcuts to Quickshell Launcher
hl.env("XDG_DATA_DIRS", "/var/lib/flatpak/exports/share:" .. os.getenv("HOME") .. "/.local/share/flatpak/exports/share:/usr/local/share:/usr/share")
hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})

-- Paradox OS Core Apps & Floating Rules
hl.on("hyprland.start", function()
    hl.exec_cmd("udiskie --smart-tray")
end)

hl.bind("SUPER + E", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/rift"))
hl.bind("SUPER + SHIFT + E", hl.dsp.exec_cmd("foot --app-id paradox-tui -e yazi"))
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("foot --app-id paradox-tui -e btop"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("paradox-shot region"))
hl.bind("PRINT", hl.dsp.exec_cmd("paradox-shot full"))
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("paradox-pick"))

hl.window_rule({ match = { class = "^(paradox-tui)$" }, float = true, center = true, size = "1080 680" })
hl.window_rule({ match = { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol|blueman-manager)$" }, float = true, center = true, size = "760 520" })
hl.window_rule({ match = { class = "^(org\\.gnome\\.Calculator|swappy)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^(org\\.gnome\\.Loupe)$" }, float = true, center = true, size = "980 680" })

-- Paradox OS Clipboard History (Super + V)
hl.bind("SUPER + V", hl.dsp.exec_cmd("qs ipc call launcher toggleClipboard"))

-- Native Wayland rendering for VS Code & Electron apps
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")


-- Paradox OS Clean Resize & Fullscreen Block
local PARADOX_BIN = os.getenv("HOME") .. "/.local/bin"

hl.config({
    general = {
        layout = "dwindle",
        border_size = 2,
        resize_on_border = true,
        extend_border_grab_area = 20,
        hover_icon_on_border = true,
    },
})

-- Move & resize windows (ALT works reliably inside VMware; SUPER works on bare metal)
hl.bind("ALT + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("ALT + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Float/tile toggle (float a single window to resize it freely anywhere)
hl.bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }))

-- Keyboard resize mode: press ALT + R, resize with arrow keys, press Escape to exit
hl.bind("ALT + R", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    hl.bind("right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })
    hl.bind("left",  hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
    hl.bind("down",  hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
    hl.bind("up",    hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })
    hl.bind("Escape", hl.dsp.submap("reset"))
end)

-- Reliable Maximize, Fullscreen, and Emergency Escape
hl.bind("SUPER + M", hl.dsp.exec_cmd(PARADOX_BIN .. "/paradox-winctl minimize"))
hl.bind("SUPER + ALT + M", hl.dsp.exec_cmd(PARADOX_BIN .. "/paradox-winctl restore-last"))
hl.bind("SUPER + F", hl.dsp.exec_cmd(PARADOX_BIN .. "/paradox-winctl expand"))
hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd(PARADOX_BIN .. "/paradox-winctl fullscreen"))
hl.bind("SUPER + Escape", hl.dsp.exec_cmd(PARADOX_BIN .. "/paradox-winctl unfullscreen"))
hl.bind("SUPER + Q", hl.dsp.window.close())


-- Paradox OS Windows 11 Window Mode & Hyprbars (Moss-Dark / Chalk-Light Sync)
local HOME = os.getenv("HOME")
local WINCTL = HOME .. "/.local/bin/paradox-winctl"

-- Auto-load hyprbars on boot (supports both direct .so build and hyprpm)
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'if [ -f \"$HOME/.local/lib/hyprland/hyprbars.so\" ]; then hyprctl plugin load \"$HOME/.local/lib/hyprland/hyprbars.so\"; else hyprpm reload; fi; hyprctl reload'")
end)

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

-- Windows 11 floating-by-default behavior (press SUPER + T anytime to snap/tile)
hl.window_rule({
    name = "paradox-win11-float",
    match = { class = "^(.*)$" },
    float = true,
})

hl.config({
    general = {
        border_size = 1,
        ["col.active_border"] = p.border_active,
        ["col.inactive_border"] = p.border_inactive,
        resize_on_border = true,
        extend_border_grab_area = 20,
        hover_icon_on_border = true,
    },
})

if hl.plugin and hl.plugin.hyprbars then
    hl.config({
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
                bar_padding = 12,
                bar_button_padding = 8,
                on_double_click = WINCTL .. " expand",
            },
        },
    })
end

-- Buttons register right-to-left in the top-right corner: [ – ] [ □ ] [ × ]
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

-- Default hyprbars OFF for all apps (so every new CSD/Electron/GTK/Flatpak app uses its own inbuilt bar)
-- Enable hyprbars ONLY for apps that have no inbuilt titlebar (terminals, minimal viewers, Qt tools)
if hl.plugin and hl.plugin.hyprbars then
    hl.window_rule({
        name = "no-hyprbars-default",
        match = { class = "^(.*)$" },
        ["hyprbars:no_bar"] = true,
    })
    hl.window_rule({
        name = "enable-hyprbars-ssd",
        match = { class = "^(foot|footclient|paradox-tui|kitty|Alacritty|org\\.wezfurlong\\.wezterm|mpv|imv|feh|sxiv|nsxiv|zathura|qt5ct|qt6ct|.*[Ss]wappy.*|.*\\.exe)$" },
        ["hyprbars:no_bar"] = false,
    })
end

-- Paradox OS Zero-Lag Drag & Universal Titlebars
hl.config({
    general = {
        snap = { enabled = false },
    },
    misc = {
        animate_manual_resizes = false,
        animate_mouse_windowdragging = false,
    },
    decoration = {
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        shadow = { enabled = false },
        blur = { enabled = false },
    },
    cursor = {
        no_hardware_cursors = 1,
    },
    plugin = {
        hyprbars = {
            bar_blur = false,
        },
    },
})

-- Use native Hyprland 0.55+ Lua animation API and disable drag/move interpolation
hl.curve("paradoxSnap", { type = "bezier", points = { { 0.22, 1.0 }, { 0.36, 1.0 } } })
hl.animation({ leaf = "windowsIn",   enabled = true,  speed = 2.4, bezier = "paradoxSnap", style = "popin 90%" })
hl.animation({ leaf = "windowsOut",  enabled = true,  speed = 2.0, bezier = "paradoxSnap", style = "popin 92%" })
hl.animation({ leaf = "windowsMove", enabled = false })
hl.animation({ leaf = "border",      enabled = false })
hl.animation({ leaf = "borderangle", enabled = false })
hl.animation({ leaf = "fade",        enabled = true,  speed = 2.0, bezier = "paradoxSnap" })
hl.animation({ leaf = "workspaces",  enabled = true,  speed = 2.5, bezier = "paradoxSnap", style = "slide" })
hl.animation({ leaf = "layers",      enabled = true,  speed = 2.0, bezier = "paradoxSnap", style = "fade" })

-- Enforce titlebars (hyprbars) and prevent oversized apps from hiding their titlebar off-screen
hl.window_rule({
    name = "paradox-force-decorate",
    match = { class = "^(.*)$" },
    decorate = true,
    opaque = true,
})

hl.window_rule({
    name = "paradox-swappy-bounds",
    match = { class = "^(.*[Ss]wappy.*)$" },
    float = true,
    decorate = true,
    size = { 960, 640 },
    center = true,
})

-- Keep newly opened floating windows safely below the top bar
hl.window_rule({
    name = "paradox-loupe-bounds",
    match = { class = "^(org\\.gnome\\.Loupe|org\\.gnome\\.Papers|org\\.gnome\\.Evince)$" },
    float = true,
    decorate = true,
    size = { 980, 660 },
    center = true,
})

-- Paradox OS Edge Drag SVGA3D Fix
hl.config({
    decoration = {
        rounding_power = 2.0,
    },
    render = {
        direct_scanout = 0,
    },
    input = {
        follow_mouse = 1,
    },
})

-- Paradox OS Rift Window Placement & Titlebar
hl.window_rule({
    name = "paradox-rift-window",
    match = { class = "^(rift|Rift|paradox-files)$" },
    float = true,
    decorate = true,
    ["hyprbars:no_bar"] = false,
    size = { 920, 560 },
    center = true,
})


-- Paradox OS Core System Daemons (Polkit Agent & USB Automounter)
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'for a in /usr/libexec/kf6/polkit-kde-authentication-agent-1 /usr/libexec/polkit-kde-authentication-agent-1 /usr/libexec/hyprpolkitagent; do [ -x \"$a\" ] && exec \"$a\"; done'")
    hl.exec_cmd("udiskie --automount --notify --no-tray")
end)

-- Paradox OS Pulse Task Manager
hl.window_rule({
    name = "paradox-pulse-window",
    match = { class = "^(pulse|Pulse)$" },
    float = true,
    decorate = true,
    ["hyprbars:no_bar"] = false,
    size = { 940, 580 },
    center = true,
})
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/pulse"))
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/pulse"))

-- Paradox OS Wave 2 Vault & Shutter
hl.window_rule({
    name = "paradox-vault-window",
    match = { class = "^(vault|Vault)$" },
    float = true,
    decorate = true,
    size = { 940, 580 },
    center = true,
})
hl.bind("Print", hl.dsp.exec_cmd("qs ipc call shutter toggle"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("qs ipc call shutter toggle"))
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/paradox-shutter rec-screen --audio=system"))

-- Paradox OS Universal Graphics & Antialiasing (Applies to ALL Qt6/QML/Wayland Apps)
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough")
hl.env("QSG_ANTIALIASING_METHOD", "msaa")
hl.env("LANG", "en_US.UTF-8")
hl.env("LC_CTYPE", "en_US.UTF-8")
