pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: theme

    readonly property bool isLight: ShellState.themeMode === "chalk"
    readonly property string accentId: ShellState.accentId
    readonly property real uiScale: ShellState.scalePreset === "compact" ? 0.94 : (ShellState.scalePreset === "spacious" ? 1.06 : 1.0)
    readonly property int panelRadius: ShellState.cornerRadius
    readonly property int cardRadius: Math.max(8, ShellState.cornerRadius - 2)
    readonly property int tileRadius: Math.max(6, ShellState.cornerRadius - 4)

    readonly property int animFast: ShellState.reduceMotion ? 0 : 130
    readonly property int animMid: ShellState.reduceMotion ? 0 : 210
    readonly property int animSlow: ShellState.reduceMotion ? 0 : 280

    // Core Moss Dark / Chalk Light Studio Palette (sampled from Figma PDF)
    readonly property color bgVoid: isLight ? "#E6E1CE" : "#10211D"
    readonly property color bgDock: isLight ? "#ECE8D7" : "#1B3028"
    readonly property color bgDockGlass: isLight ? "#EBEDE8D6" : "#E81B3028"
    readonly property color bgPanel: isLight ? "#F3EFE0" : "#1D3029"
    readonly property color bgPanelGlass: isLight ? "#F4F3EFE0" : "#ED1D3029"
    readonly property color bgSurface: isLight ? "#EAE5D2" : "#22362D"
    readonly property color bgTile: isLight ? "#E1DBC6" : "#263D31"
    readonly property color bgTileAlt: isLight ? "#D7D0B9" : "#2C4536"
    readonly property color bgTileHover: isLight ? "#CFC7AE" : "#354F3C"
    readonly property color bgElevated: bgTileAlt

    // High-contrast contrasting chalk card (Weightless card, active launcher row, lock password pill)
    readonly property color surfaceChalk: isLight ? "#FFFDF6" : "#EAE6D2"
    readonly property color surfaceChalkBright: isLight ? "#FFFFFF" : "#F0EBD8"
    readonly property color textOnChalk: "#1D3029"
    readonly property color textMutedOnChalk: "#586C5F"

    // Borders
    readonly property color borderHairline: isLight ? "#1F1D3029" : "#1CEAE6D2"
    readonly property color borderSubtle: isLight ? "#2E1D3029" : "#2BEAE6D2"
    readonly property color borderStrong: isLight ? "#441D3029" : "#40EAE6D2"

    // Typography Colors
    readonly property color textPrimary: isLight ? "#15251D" : "#EEE9D6"
    readonly property color textBone: textPrimary
    readonly property color textSecondary: isLight ? "#3E5448" : "#B6C7B6"
    readonly property color textMuted: isLight ? "#5B7064" : "#90A496"
    readonly property color textDim: isLight ? "#7A8D81" : "#6D8275"
    readonly property color textInactive: isLight ? "#8FA095" : "#5B7063"

    // Accent Swatches (Pistachio, Terracotta, Mist, Orchid, Chalk)
    readonly property var accentSwatches: [
        { id: "pistachio", name: "Pistachio", tagline: "Pistachio · a quiet kind of vibrant", hex: "#C8E8BC", soft: "#AFD2A3", onAccent: "#16261E" },
        { id: "terracotta", name: "Terracotta", tagline: "Terracotta · warm sculptural clay", hex: "#F1A781", soft: "#D79976", onAccent: "#1D2821" },
        { id: "mist", name: "Mist", tagline: "Mist · slate atmospheric cool", hex: "#A7C7CC", soft: "#8BAEB4", onAccent: "#16261E" },
        { id: "orchid", name: "Orchid", tagline: "Orchid · muted botanical dusk", hex: "#E3B6C9", soft: "#C99AB0", onAccent: "#1D2622" },
        { id: "chalk", name: "Chalk", tagline: "Chalk · pure warm monochrome", hex: "#E9E4D0", soft: "#D2CCB7", onAccent: "#16261E" }
    ]

    readonly property var activeSwatch: {
        for (let i = 0; i < accentSwatches.length; i++) {
            if (accentSwatches[i].id === accentId) return accentSwatches[i];
        }
        return accentSwatches[0];
    }

    readonly property color accent: activeSwatch.hex
    readonly property color accentSoft: activeSwatch.soft
    readonly property color textOnAccent: activeSwatch.onAccent
    readonly property string accentTagline: activeSwatch.tagline

    // Semantic Coral / Terracotta (Active Space Pill, Volume Fill, Destructive Confirmation Only)
    readonly property color accentCoral: "#F1A781"
    readonly property color accentCoralDark: "#D79976"
    readonly property color accentCoralSoft: "#33F1A781"
    readonly property color textOnCoral: "#1B2922"

    // Compat aliases
    readonly property color accentPlay: accentCoral
    readonly property color accentPlaySoft: accentCoralSoft

    // Fonts (static crisp Inter weights + JetBrains Mono)
    readonly property string fontDisplay: "Inter Display"
    readonly property string fontUI: "Inter"
    readonly property string fontMono: "JetBrains Mono"
    readonly property string fontIcons: "Material Icons Outlined"
}
