hl.monitor({ output = "", mode = "1920x1080@60", position = "auto", scale = 1.5 })

-- Software rasterizer required for VMware vmwgfx Wayland stability
hl.env("QT_QUICK_BACKEND", "software")
hl.env("QS_ICON_THEME", "Papirus-Dark")

hl.config({
    cursor = {
        no_hardware_cursors = 1,
    },
    debug = {
        vfr = true,
    },
    misc = {
        disable_hyprland_guiutils_check = true,
    },
    general = {
        gaps_in = 6,
        gaps_out = { top = 8, right = 10, bottom = 8, left = 64 },
        border_size = 1,
    },
    decoration = {
        rounding = 16,
        blur = {
            enabled = true,
            size = 8,
            passes = 2,
            noise = 0.03,
            contrast = 1.06,
            brightness = 0.94,
            vibrancy = 0.2,
            new_optimizations = true,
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
hl.bind("SUPER + Q", hl.dsp.exec_cmd("foot"))
hl.bind("SUPER + C", hl.dsp.window.close())
hl.bind("ALT + SHIFT + Q", hl.dsp.exit())
hl.bind("SUPER + M", hl.dsp.exit())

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

hl.on("hyprland.start", function()
    hl.exec_cmd("vmtoolsd -n vmusr")
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("quickshell")
end)
