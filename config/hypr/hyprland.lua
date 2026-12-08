hl.monitor({ output = "", mode = "1920x1080@60", position = "auto", scale = 1.5 })

-- Software rasterizer required for VMware vmwgfx Wayland stability
hl.env("XWAYLAND_NO_GLAMOR", "1")
hl.env("QT_QUICK_BACKEND", "software")
hl.env("QS_ICON_THEME", "Papirus-Dark")

hl.config({
    cursor = {
        no_hardware_cursors = 1,
    },
    debug = {
        vfr = true,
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
hl.bind("SUPER + E", hl.dsp.exec_cmd("qs ipc call wheel toggle"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("qs ipc call notifications toggle"))
hl.bind("SUPER + Comma", hl.dsp.exec_cmd("qs ipc call settings toggle"))
hl.bind("SUPER + X", hl.dsp.exec_cmd("qs ipc call session toggle"))
hl.bind("SUPER + L", hl.dsp.exec_cmd("qs ipc call paradox lock"))
hl.bind("SUPER + G", hl.dsp.exec_cmd("qs ipc call paradox togglePlayMode"))
hl.bind("ALT + G", hl.dsp.exec_cmd("qs ipc call paradox togglePlayMode"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("qs ipc call paradox captureRegion"))

-- Backend daemons (clipboard history, portals env, polkit agent, shell)
hl.on("hyprland.start", function()
    hl.exec_cmd("vmtoolsd -n vmusr")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("/usr/libexec/hyprpolkitagent || /usr/libexec/kf6/polkit-kde-authentication-agent-1 || lxqt-policykit-agent")
    hl.exec_cmd("quickshell")
    -- Lock with Paradox PAM WlSessionLock immediately after boot
    hl.exec_cmd("sh -c 'for i in $(seq 1 30); do qs ipc call paradox lock && break; sleep 0.2; done'")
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

hl.bind("SUPER + E", hl.dsp.exec_cmd("nautilus"))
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

-- Paradox OS Window Resize & Fullscreen Controls
local BIN = os.getenv("HOME") .. "/.local/bin"
hl.env("PATH", BIN .. ":" .. (os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"))

hl.config({
    general = {
        resize_on_border = true,
        extend_border_grab_area = 16,
        hover_icon_on_border = true,
    },
})

-- Free mouse move & resize (works on both tiled splits and floating windows)
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("ALT + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("ALT + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Toggle floating so any window can be dragged & resized freely anywhere
hl.bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }))

-- Precision keyboard resize (hold Super + Ctrl + Arrow keys)
hl.bind("SUPER + CTRL + right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })
hl.bind("SUPER + CTRL + left",  hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
hl.bind("SUPER + CTRL + down",  hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
hl.bind("SUPER + CTRL + up",    hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })
hl.bind("SUPER + ALT + right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })
hl.bind("SUPER + ALT + left",  hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
hl.bind("SUPER + ALT + down",  hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
hl.bind("SUPER + ALT + up",    hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })

-- Reliable Minimize, Smart Expand/Un-fullscreen, True Fullscreen, and Close
hl.bind("SUPER + M", hl.dsp.exec_cmd(BIN .. "/paradox-winctl minimize"))
hl.bind("SUPER + ALT + M", hl.dsp.exec_cmd(BIN .. "/paradox-winctl restore-last"))
hl.bind("SUPER + F", hl.dsp.exec_cmd(BIN .. "/paradox-winctl expand"))
hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd(BIN .. "/paradox-winctl fullscreen"))
hl.bind("SUPER + Q", hl.dsp.window.close())
