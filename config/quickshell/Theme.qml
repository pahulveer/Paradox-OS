pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: theme

    // --- Reactive 5-Realm Tokens (driven by ~/.config/paradox/realm.json) ---
    readonly property string realmId: ShellState.realmId
    readonly property string realmName: ShellState.realmName
    readonly property string realmTagline: ShellState.realmTagline
    readonly property bool isLight: ShellState.realmLight
    readonly property string accentId: ShellState.accentId
    readonly property real uiScale: ShellState.scalePreset === "compact" ? 0.94 : (ShellState.scalePreset === "spacious" ? 1.06 : 1.0)

    readonly property int cardRadius: ShellState.realmCardRadius
    readonly property int pillRadius: ShellState.realmPillRadius
    readonly property int capsuleRadius: realmId === "sumi" ? 0 : (realmId === "monolith" ? 2 : (realmId === "chronograph" ? 4 : 999))
    readonly property int panelRadius: ShellState.realmCardRadius
    readonly property int tileRadius: ShellState.realmPillRadius
    readonly property int borderWidth: ShellState.realmBorderWidth
    readonly property bool specularRim: ShellState.realmSpecularRim
    readonly property color specularColor: isLight ? "#8CFFFFFF" : "#38FFFFFF"

    readonly property var pal: ShellState.realmPalette || ({})
    readonly property color bg:       pal.bg       || (isLight ? "#F4F2EC" : "#0D1210")
    readonly property color rail:     pal.rail     || (isLight ? "#ECE9E1" : "#111715")
    readonly property color surface:  pal.surface  || (isLight ? "#E6E3DA" : "#161E1B")
    readonly property color elevated: pal.elevated || (isLight ? "#DDD9CE" : "#1E2824")
    readonly property color stroke:   pal.stroke   || (isLight ? "#D4CFC2" : "#222E29")
    readonly property color fg:       pal.fg       || (isLight ? "#141917" : "#ECEAE4")
    readonly property color muted:    pal.muted    || (isLight ? "#636D68" : "#7F8E87")
    readonly property color accent:   pal.accent   || (isLight ? "#C96A44" : "#EFA27A")
    readonly property color accentFg: pal.accentFg || (isLight ? "#F4F2EC" : "#0D1210")
    readonly property color moss:     pal.moss     || (isLight ? "#35634E" : "#8FB89F")
    readonly property color slate:    pal.slate    || (isLight ? "#3A6478" : "#86AAB8")
    readonly property color danger:   pal.danger   || (isLight ? "#B54A3A" : "#D47A6A")

    readonly property int animFast: ShellState.reduceMotion ? 0 : 130
    readonly property int animMid: ShellState.reduceMotion ? 0 : 210
    readonly property int animSlow: ShellState.reduceMotion ? 0 : 280

    // Legacy / Semantic Shell Aliases mapped cleanly onto active Realm palette
    readonly property color bgVoid: bg
    readonly property color bgDock: rail
    readonly property color bgDockGlass: Qt.rgba(rail.r, rail.g, rail.b, realmId === "vitreous" ? 0.80 : 0.92)
    readonly property color bgPanel: surface
    readonly property color bgPanelGlass: Qt.rgba(surface.r, surface.g, surface.b, realmId === "vitreous" ? 0.84 : 0.95)
    readonly property color bgSurface: surface
    readonly property color bgTile: elevated
    readonly property color bgTileAlt: elevated
    readonly property color bgTileHover: Qt.lighter(elevated, isLight ? 0.95 : 1.14)
    readonly property color bgElevated: elevated

    // High-contrast card (Weightless card, active launcher row, lock password pill)
    readonly property color surfaceChalk: isLight ? "#FFFFFF" : fg
    readonly property color surfaceChalkBright: isLight ? "#FFFFFF" : "#F5F2EA"
    readonly property color textOnChalk: isLight ? fg : bg
    readonly property color textMutedOnChalk: isLight ? muted : Qt.rgba(bg.r, bg.g, bg.b, 0.68)

    // Borders
    readonly property color borderHairline: stroke
    readonly property color borderSubtle: Qt.rgba(stroke.r, stroke.g, stroke.b, 0.85)
    readonly property color borderStrong: Qt.lighter(stroke, isLight ? 0.85 : 1.25)

    // Typography Colors
    readonly property color textPrimary: fg
    readonly property color textBone: fg
    readonly property color textSecondary: Qt.rgba(fg.r, fg.g, fg.b, 0.80)
    readonly property color textMuted: muted
    readonly property color textDim: Qt.rgba(muted.r, muted.g, muted.b, 0.82)
    readonly property color textInactive: Qt.rgba(muted.r, muted.g, muted.b, 0.62)

    // Accent Swatches (legacy compatibility)
    readonly property var accentSwatches: [
        { id: "pistachio", name: "Pistachio", tagline: "Pistachio · a quiet kind of vibrant", hex: moss, soft: moss, onAccent: accentFg },
        { id: "terracotta", name: "Terracotta", tagline: "Terracotta · warm sculptural clay", hex: accent, soft: accent, onAccent: accentFg },
        { id: "mist", name: "Mist", tagline: "Mist · slate atmospheric cool", hex: slate, soft: slate, onAccent: accentFg },
        { id: "orchid", name: "Orchid", tagline: "Orchid · muted botanical dusk", hex: "#E3B6C9", soft: "#C99AB0", onAccent: "#1D2622" },
        { id: "chalk", name: "Chalk", tagline: "Chalk · pure warm monochrome", hex: fg, soft: muted, onAccent: bg }
    ]

    readonly property var activeSwatch: {
        for (let i = 0; i < accentSwatches.length; i++) {
            if (accentSwatches[i].id === accentId) return accentSwatches[i];
        }
        return accentSwatches[0];
    }

    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.22)
    readonly property color textOnAccent: accentFg
    readonly property string accentTagline: realmTagline

    // Semantic Coral / Active Accent
    readonly property color accentCoral: accent
    readonly property color accentCoralDark: Qt.darker(accent, 1.15)
    readonly property color accentCoralSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.20)
    readonly property color textOnCoral: accentFg

    // Compat aliases
    readonly property color accentPlay: accent
    readonly property color accentPlaySoft: accentCoralSoft

    // Fonts
    readonly property string fontDisplay: "Inter Display"
    readonly property string fontUI: "Inter"
    readonly property string fontMono: "JetBrains Mono"
    readonly property string fontIcons: "Material Icons Outlined"
}
