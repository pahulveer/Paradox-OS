# Paradox OS

[![Release](https://img.shields.io/github/v/release/pahulveer/Paradox-OS?style=flat-square&color=EFA27A)](https://github.com/pahulveer/Paradox-OS/releases/latest)
[![Base](https://img.shields.io/badge/Fedora-45-8FB89F?style=flat-square)](https://fedoraproject.org/)
[![Compositor](https://img.shields.io/badge/Hyprland-Wayland-86AAB8?style=flat-square)](https://hyprland.org/)
[![UI](https://img.shields.io/badge/Qt6%20%2B%20Quickshell-ParadoxUI%201.0-ECEAE4?style=flat-square)](https://quickshell.outfoxxed.me/)

**Paradox OS** is a custom Fedora-based Wayland desktop operating system engineered around **Hyprland (Lua)**, **Quickshell**, a live-morphing **5-World Realm Architecture**, and a suite of **10 native C++20 / Qt6 applications** built on a shared `ParadoxUI 1.0` design-system runtime.

---

## Table of Contents

1. [System Architecture](#system-architecture)
2. [The 5-Realm Multi-World Engine](#the-5-realm-multi-world-engine)
3. [Compositor & Window System (Hyprland Lua)](#compositor--window-system-hyprland-lua)
4. [Quickshell Desktop Shell & Radial Command Crown](#quickshell-desktop-shell--radial-command-crown)
5. [ParadoxUI 1.0 & Native C++20 / Qt6 Application Suite](#paradoxui-10--native-c20--qt6-application-suite)
6. [CLI & System Orchestration (`bin/`)](#cli--system-orchestration-bin)
7. [Boot Greeter (`greetd` + Paradox Gate)](#boot-greeter-greetd--paradox-gate)
8. [Download & Install (Live ISO)](#download--install-live-iso)
9. [Build From Source, Self-Repair & ISO Pipeline](#build-from-source-self-repair--iso-pipeline)
10. [Core Keybinds](#core-keybinds)
11. [Repository Layout](#repository-layout)

---

## System Architecture

Paradox OS is organized as four decoupled layers synchronized by a single reactive JSON state file (`~/.config/paradox/realm.json`) and a mirrored boot-safe copy (`/var/lib/paradox-gate/realm.json`):

```
┌───────────────────────────────────────────────────────────────────────────┐
│                         BOOT & SESSION LAYER                              │
│   greetd ──▶ Hyprland (/etc/greetd/hyprland.conf) ──▶ Paradox Gate (C++)  │
│              reads /var/lib/paradox-gate/{realm.json, wallpaper.png}      │
└────────────────────────────────────┬──────────────────────────────────────┘
                                     ▼
┌───────────────────────────────────────────────────────────────────────────┐
│                     COMPOSITOR & WINDOW SYSTEM                            │
│   Hyprland Lua (hyprland.lua + window-system.lua + hyprbars.so)           │
│   • Dynamic rounding, borders, gaps, floating/tiled rules per Realm       │
│   • paradox-winctl (minimize/restore/expand/close) & paradox-ws (desktops)│
└────────────────────────────────────┬──────────────────────────────────────┘
                                     ▼
┌───────────────────────────────────────────────────────────────────────────┐
│                    DESKTOP SHELL (QUICKSHELL QML)                         │
│   ShellState.qml (FileView watcher, IPC, PipeWire, MPRIS, Notifications)  │
│   Theme.qml ──▶ Bar, DesktopHome, Launcher (+cliphist), EdgeWheel Crown,  │
│                 ControlCenter, Spaces, LockScreen, Wallpaper              │
└────────────────────────────────────┬──────────────────────────────────────┘
                                     ▼
┌───────────────────────────────────────────────────────────────────────────┐
│                PARADOXUI 1.0 & NATIVE C++20 / QT6 APPS                    │
│   ParadoxApp.h + PxTheme (QFileSystemWatcher) + PxBox (CurveRenderer)     │
│   Apps: odin, rift, pulse, vault, aether, scribe, prism, folio, echo      │
└───────────────────────────────────────────────────────────────────────────┘
```

### Key Architectural Principles
* **Zero-Polling Reactivity:** Both Quickshell (`FileView` with `watchChanges: true`) and C++20 Qt6 apps (`PxTheme` via `QFileSystemWatcher`) react instantaneously to filesystem updates on `~/.config/paradox/realm.json` and `sound.json` without background polling loops.
* **Single Source of Truth for Geometry & Color:** Changing a Realm via `paradox-realm`, the Radial Command Crown (`Alt + W`), or **Odin → Personalization** atomically updates:
  1. `~/.config/paradox/realm.json` & `/var/lib/paradox-gate/realm.json`
  2. GTK3/GTK4 (`active.css`), Qt5/Qt6 (`qt-active.conf`), Firefox (`active-chrome.css`), Foot (`paradox-theme.ini`), and Neovim
  3. Hyprland `window-system.lua` (rounding, border width, gaps, `hyprbars` colors, floating vs. tiled mode)
  4. XCursor theme/size (`hyprctl setcursor` + `XCURSOR_THEME`/`XCURSOR_SIZE`)
  5. Procedural 1080p wallpaper (`swww` / `swaybg` + Quickshell `Wallpaper.qml`)
  6. Realm acoustic shift cue (`paradox-sound play shift`)
* **VMware SVGA3D & Wayland Resilience:** `ParadoxApp.h` configures `QT_QPA_PLATFORM=wayland`, `QT_WAYLAND_DISABLE_WINDOWDECORATION=1`, `QT_SCALE_FACTOR_ROUNDING_POLICY=PassThrough`, and `Shape.CurveRenderer` (avoiding MSAA FBO stalls on virtual GPUs).

---

## The 5-Realm Multi-World Engine

`paradox-realm` drives five distinct visual, structural, and acoustic Worlds, each supporting both **Dark** and **Chalk-Light** polarities (`10` procedural 1920×1080 wallpapers generated by `paradox-wallgen` and `20` synthesized WAV cues in `assets/sounds/`):

| Realm | Tagline | Corner Radius | Border | Layout Mode | Command Crown Form | Audio Signature |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Moss** | Organic Sanctuary | `12px` | `1px` | Floating | Circular polar dial | Pentatonic wood-chime harmonics |
| **Chronograph** | Watchmaker's Instrument | `4px` | `1px` | Floating | 36-tick horological bezel + vernier needle | Mechanical escapement ticks & brass bell |
| **Sumi** | Brutalist Manga & Ink | `0px` | `2px` | Tiled | Katana sector fan + vermilion Hanko stamp | Hyoshigi woodblock & sumi transient |
| **Vitreous** | Liquid-Glass Refraction | `16px` | `1px` + specular rim | Floating | Double-rimmed glass astrolabe | Liquid-glass crystal harmonics |
| **Monolith** | Neo-Brutalist Concrete | `2px` | `2px` | Tiled | Stepped rectilinear concrete turret + datum bar | Architectural sub-bass impulse |

---

## Compositor & Window System (Hyprland Lua)

* **`config/hypr/hyprland.lua`:** Core Hyprland 0.55+ Lua configuration, keybinds, animation curves (`hl.curve` / `hl.animation`), environment variables, and autostart daemons (`polkit-kde-authentication-agent-1`, `udiskie`, Quickshell).
* **`config/hypr/window-system.lua`:** Declarative window framing engine that parses `~/.config/paradox/realm.json`, loads `hyprbars.so` (`hl.plugin.load`), configures server-side `– □ ×` titlebar buttons routed through `paradox-winctl`, sets `XCURSOR_THEME`/`XCURSOR_SIZE`, and enforces floating/centered rules (`paradox-anaconda-window`, `paradox-pulse-window`, etc.).
* **`bin/paradox-winctl`:** Unified window control script (`minimize`, `restore`, `restore-last`, `expand`, `close`) using `special:minimized` scratchpad and `fullscreen_state` inspection so `Super + F` cleanly toggles maximize/fullscreen.
* **`bin/paradox-ws`:** Persistent virtual desktop engine tracking created workspace IDs in `~/.config/paradox/workspaces.json` so empty workspaces stay alive until explicitly closed (`Super + Ctrl + D` to create, neighboring migration on close).

---

## Quickshell Desktop Shell & Radial Command Crown

Located in `config/quickshell/`, the shell is lazy-loaded via `Loader` + keep-alive timers in `shell.qml`:

* **`ShellState.qml` & `Theme.qml`:** Central state & reactive Realm token provider (`FileView` on `realm.json`, `sound.json`, `shutter-state.json`, `state.json`), Hyprland IPC/raw-event listeners, `paradox-ws` / `paradox-appctl` / `cliphist` integration, PipeWire audio, MPRIS media, and `NotificationServer`.
* **`Bar.qml`:** Top floating rail with Paradox wordmark, center clock flanked symmetrically by chronological minimized-window dock icons (`leftMinimized` / `rightMinimized`), system status cluster, and the left Utility Dock (with fullscreen emerging circle handle).
* **`EdgeWheel.qml` (Radial Command Crown):** Right-edge `Alt + W` polar radial instrument with 7 detents (`01 AUDIO`, `02 MEDIA`, `03 WINDOWS`, `04 DISPLAY`, `05 RIFT`, `06 TOOLS`, `07 WORLD`), Browse vs. Tune state machine, live Realm-morphing geometry, and `paradox-sound` tactile cues.
* **`Launcher.qml`:** `Super + Space` / `Super + V` launcher with **Apps**, **Actions**, and **Clipboard** (`cliphist list` + image preview + `Shift+Delete` single-entry removal + auto-paste).
* **`DesktopHome.qml`, `ControlCenter.qml`, `LockScreen.qml`, `Spaces.qml`, `Notifications.qml`:** Realm-adapted desktop widgets (`Clock`, `In The Flow`, `Focus Session`, `System Pulse`), quick toggles (including **Soundscapes**), PAM `WlSessionLock`, and workspace switcher.

---

## ParadoxUI 1.0 & Native C++20 / Qt6 Application Suite

### `lib/paradox-ui/`
* **`include/ParadoxApp.h`:** Initializes Wayland graphics env, configures `Basic` Qt Quick style, adds `~/Paradox-OS/lib/paradox-ui/qml`, `/opt/paradox-os/lib/paradox-ui/qml`, and `/usr/local/share/paradox-ui/qml` import paths, exposes `PxTheme` to root context + `ParadoxCore`, and provides `Paradox::resolveQml()` for portable QML lookup.
* **`include/ParadoxTheme.h` (`PxTheme`):** Watches `~/.config/paradox/realm.json` via `QFileSystemWatcher` and exposes live Realm colors, `cardRadius`, `pillRadius`, `radiusScale`, `borderWidth`, and `specularRim`.
* **`qml/ParadoxUI/PxBox.qml` & `PxWindowHandles.qml`:** `Shape.CurveRenderer` analytical rounded/sharp surface primitive and native Wayland edge-resize/drag handles.

### Native Applications (`apps/`)

| Binary | Role | Key Features |
| :--- | :--- | :--- |
| **`odin`** | Settings & Hardware Hub | 9 modules (System, Bluetooth, Network, Personalization + 5-Realm gallery, Sound, Display, Mouse & Keyboard, Power, Privacy), `Ctrl+F` search, live Hyprland tuning |
| **`rift`** | Dual-Pane File Manager | `F3` Split Dual-Pane Commander (`Tab`, `F5` Copy, `F6` Move, `Swap`), multi-tabs (`Ctrl+T`/`Ctrl+W`), `Ctrl+L` path edit, Trash Vault, async archives, `sudo` password-gated hidden files |
| **`pulse`** | System Monitor | Process tree, CPU/memory telemetry, live open port inspector (`Ctrl+Shift+Esc` / `Super+Shift+M`) |
| **`vault`** | Disk & Partition Utility | `lsblk -J` proportional partition map, `udisksctl` mount/unmount/eject, SMART health, Polkit format, USB ISO flasher |
| **`aether`** | Software Center | Unified Fedora `dnf` + Flathub package browser, updater, and 1-click installer |
| **`scribe`** | Text & Code Editor | Multi-tab editor with line gutter, auto-session restore, and live split Markdown preview |
| **`prism`** | Image Viewer | Folder filmstrip, zoom/pan, pixel hex eyedropper, rotate/flip, Set as Wallpaper |
| **`folio`** | PDF Reader | Poppler Qt6 high-DPI rendering, table of contents, text search, Dark-Mode page invert |
| **`echo`** | Media Player | Qt6 Multimedia audio/video playback, folder playlists, playback speed, compact Mini-Player |
| **`paradox-gate`** | Boot Login Greeter | Native `greetd` JSON-over-`QLocalSocket` (`$GREETD_SOCK`) IPC, `--preview` mode, Realm wallpaper & clock |

---

## CLI & System Orchestration (`bin/`)

| Command | Purpose |
| :--- | :--- |
| `paradox-realm` | Switch Realms & polarities (`set <id> [dark\|light]`, `next`, `prev`, `polarity toggle`, `status`), sync GTK/Qt/Firefox/Foot/Neovim/Hyprland/cursors/`/var/lib/paradox-gate` |
| `paradox-doctor` | End-to-end integrity audit & `--fix` self-repair across scripts, 9 native apps, `.desktop` files, `hyprbars`, Polkit, `udiskie`, Quickshell, wallpapers, and `realm.json` |
| `paradox-sound` | Realm WAV soundscape controller (`on`, `off`, `toggle`, `status`, `play <tick\|open\|notify\|shift>`) |
| `paradox-fetch` | Realm-aware terminal identity banner hooked into `~/.zshrc` |
| `paradox-shutter` | Unified screenshot (`grim`/`slurp`/`swappy`) and Wayland screen recorder (`wf-recorder`) with `shutter-state.json` |
| `paradox-winctl` | Hyprland 0.55+ Lua window control (`minimize`, `restore`, `restore-last`, `expand`, `close`) |
| `paradox-ws` | Persistent Windows-style virtual desktop manager (`list`, `new`, `switch`, `close`, `next`, `prev`) |
| `paradox-appctl` | `.desktop` resolver, RPM/Flatpak metadata inspector, sidebar pin manager, and terminal uninstaller |
| `paradox-installer` | Live ISO guard + Polkit check launching `liveinst` (Anaconda WebUI) |
| `paradox-theme-sync` | Polarity sync wrapper delegating to `paradox-realm polarity` |

---

## Boot Greeter (`greetd` + Paradox Gate)

Because `greetd` runs under the unprivileged `greeter` user (which cannot traverse `0700` home directories), `paradox-realm` mirrors the active `realm.json` and `wallpaper.png` into `/var/lib/paradox-gate/` (`0644`, `wheel`-writable `2775` on installed systems), while `paradox-gate` and `ParadoxUI` QML are installed system-wide in `/usr/local/bin/paradox-gate`, `/usr/local/share/paradox-gate/`, and `/usr/local/share/paradox-ui/qml/`.

---

## Download & Install (Live ISO)

* **Latest Release:** [https://github.com/pahulveer/Paradox-OS/releases/latest](https://github.com/pahulveer/Paradox-OS/releases/latest)
* **Release Tag (`v1.0.0`):** [https://github.com/pahulveer/Paradox-OS/releases/tag/v1.0.0](https://github.com/pahulveer/Paradox-OS/releases/tag/v1.0.0)
* **Live ISO Credentials:** Username `liveuser` · Password `paradox`

Because GitHub Releases enforces a 2 GiB per-file limit and `Paradox-OS-1.0-Fedora45-x86_64.iso` is ~2.5 GB, release assets are published as `1800M` split parts alongside `reassemble-iso.sh` and `SHA256SUMS`:

```bash
# Reassemble the split ISO parts and verify checksums
cat Paradox-OS-*.iso.part.* > Paradox-OS-1.0-Fedora45-x86_64.iso
sha256sum -c SHA256SUMS
```

### Flashing, Testing & Disk Installation
* **Paradox Vault:** Open **Vault** (`vault`), select your USB drive, and click **Flash ISO**.
* **Linux `dd`:**
  ```bash
  sudo dd if=Paradox-OS-1.0-Fedora45-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
  ```
* **VMware / QEMU:** Create a Fedora 64-bit VM (4 GB+ RAM, 3D acceleration enabled) and attach the `.iso`.
* **Install to Disk:** Log in at **Paradox Gate** (`liveuser` / `paradox`), open the **Launcher** (`Super + Space`), and run **Install Paradox OS** (`paradox-installer` / Anaconda WebUI).

---

## Build From Source, Self-Repair & ISO Pipeline

```bash
# 1. Full Fedora installation (dependencies, config symlinks, wallgen, 9 native apps, Paradox Gate)
./install.sh

# 2. Rebuild all native apps, regenerate 10 wallpapers, link scripts/.desktops, and run paradox-doctor
./build-all.sh

# 3. Verify or auto-repair system health
paradox-doctor
paradox-doctor --fix

# 4. Build a bootable Live ISO (syncs host RPMs/Flatpaks, stages /opt/paradox-os & /etc/skel, runs livemedia-creator --no-virt)
./iso/build-iso.sh

# 5. Publish (and auto-split if >= 1.95 GiB) the ISO to GitHub Releases
./iso/publish-release.sh v1.0.0
```

---

## Core Keybinds

| Shortcut | Action |
| :--- | :--- |
| `Super + Space` | Open Paradox Launcher (Apps / Actions / Clipboard) |
| `Alt + W` | Toggle Radial Command Crown |
| `Super + V` | Toggle Clipboard History (`cliphist`) |
| `Super + W` | Toggle Workspaces Overlay |
| `Super + Ctrl + D` | Create New Virtual Desktop (`paradox-ws`) |
| `Super + I` | Open **Odin** Settings Hub |
| `Super + E` | Open **Rift** File Manager (`F3` Dual-Pane, `Tab` switch, `F5` Copy, `F6` Move) |
| `Ctrl + Shift + Esc` / `Super + Shift + M` | Open **Pulse** Task Manager |
| `Alt + Enter` | Open Foot Terminal (`paradox-fetch` telemetry) |
| `Print` / `Super + Shift + S` | Screenshot (**Shutter**) |
| `Super + Shift + R` | Screen Recording (**Shutter** / `wf-recorder`) |
| `Super + M` / `Super + F` | Minimize / Toggle Maximize-Fullscreen (`paradox-winctl`) |
| `Super + L` | Lock Screen (`LockScreen.qml` PAM) |

---

## Repository Layout

```text
Paradox-OS/
├── apps/                  # 10 native C++20 / Qt6 applications (odin, rift, pulse, vault, aether, scribe, prism, folio, echo, paradox-gate)
├── assets/
│   ├── sounds/            # 20 synthesized Realm WAV cues (tick, open, notify, shift × 5 Realms)
│   └── wallpapers/        # 10 procedural 1920×1080 Realm wallpapers (Dark + Light × 5 Realms)
├── bin/                   # CLI & system orchestration scripts (paradox-realm, paradox-doctor, paradox-sound, paradox-winctl, paradox-ws, ...)
├── config/
│   ├── applications/      # .desktop launcher templates
│   ├── environment.d/     # Wayland & Qt6 rendering environment
│   ├── firefox/           # Dual-mode Void/Moss/Chalk userChrome & userContent CSS
│   ├── foot/              # Foot terminal config + live paradox-theme.ini
│   ├── gtk-3.0/ & gtk-4.0/# Dual-mode GTK dark/light CSS
│   ├── hypr/              # Hyprland 0.55+ Lua (hyprland.lua, window-system.lua)
│   ├── nvim/              # Zero-dependency Lua Neovim config & Paradox colorscheme
│   ├── qt5ct/ & qt6ct/    # Dual-mode Qt palette configs
│   └── quickshell/        # Full Quickshell QML desktop shell & Radial Command Crown
├── iso/                   # Live ISO Kickstart (paradox-live.ks), host sync (sync-host-apps.sh), builder (build-iso.sh), publisher (publish-release.sh)
├── lib/paradox-ui/        # Shared ParadoxUI 1.0 C++/QML library (ParadoxApp.h, ParadoxTheme.h, PxBox.qml, PxWindowHandles.qml, wallgen/)
├── themes/vscode/         # Local Paradox Void/Bone VS Code theme extension
├── build-all.sh           # Single-command native build + wallpaper + link + doctor pipeline
├── install.sh             # Full Fedora dependency + config + build + Paradox Gate installer
└── README.md              # Architecture & usage documentation
```
