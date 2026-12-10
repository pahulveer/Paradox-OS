---
description: Fetch Stitch UI design tokens, implement a Paradox OS Realm across all apps/shell/ISO, compile, and run OpenCode review
---
1. Read `specs/REALM_SPEC.md` in full to confirm all structural, behavioral, and ISO requirements.
2. Use the Stitch MCP server (`get_project` / `get_screen`) to fetch the target Realm's visual palette, spacing, corner radii, typography, and component layout, and save the extracted values to `specs/STITCH_DNA.md`.
3. Implement the Realm across:
   - `lib/paradox-ui/` (`PxTheme` + `PxBox`)
   - All 9 C++20/Qt6 apps (`rift`, `pulse`, `vault`, `nexus`, `aether`, `scribe`, `prism`, `folio`, `echo`)
   - `config/quickshell/` (Radial Crown, Utility Dock/Sidebar, Top Bar, Desktop Widgets, Launcher, Control Center)
   - `config/hypr/window-system.lua` & `bin/paradox-realm`
4. Compile every C++20 app with `cmake --build` and validate QML syntax (`qs -v`) and Hyprland config (`hyprctl configerrors`).
5. Run `~/.local/bin/paradox-review` in the terminal to execute OpenCode's headless code review. If `specs/REVIEW_REPORT.md` lists any defects, fix every item and re-run `~/.local/bin/paradox-review` until it outputs `PASS`.
