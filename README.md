# Paradox OS

[![Release](https://img.shields.io/github/v/release/pahulveer/Paradox-OS?style=flat-square&color=EFA27A)](https://github.com/pahulveer/Paradox-OS/releases/latest)
[![Base](https://img.shields.io/badge/Fedora-45-8FB89F?style=flat-square)](https://fedoraproject.org/)
[![Compositor](https://img.shields.io/badge/Hyprland-Wayland-86AAB8?style=flat-square)](https://hyprland.org/)

**Paradox OS** is a custom Fedora-based Wayland distribution built around **Hyprland**, **Quickshell**, a live-morphing **5-World Realm Architecture**, and a suite of native **C++20 / Qt6** applications powered by `ParadoxUI 1.0`.

---

## Download & Install (Live ISO)

* **Latest Release:** [https://github.com/pahulveer/Paradox-OS/releases/latest](https://github.com/pahulveer/Paradox-OS/releases/latest)
* **Release Tag (`v1.0.0`):** [https://github.com/pahulveer/Paradox-OS/releases/tag/v1.0.0](https://github.com/pahulveer/Paradox-OS/releases/tag/v1.0.0)
* **Live ISO Credentials:** Username `liveuser` · Password `paradox`

Because GitHub Releases enforces a 2 GiB per-file asset limit and the full `Paradox-OS-1.0-Fedora45-x86_64.iso` image is ~2.5 GB, release assets are published as `1800M` split parts alongside `reassemble-iso.sh` and `SHA256SUMS`:

```bash
# Reassemble the split ISO parts and verify checksums
cat Paradox-OS-*.iso.part.* > Paradox-OS-1.0-Fedora45-x86_64.iso
sha256sum -c SHA256SUMS
```

### Flashing & Booting
* **Paradox Vault:** Open **Vault** (`vault`), select your USB drive, and click **Flash ISO**.
* **Linux `dd`:**
  ```bash
  sudo dd if=Paradox-OS-1.0-Fedora45-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
  ```
* **Ventoy / Rufus:** Copy the reassembled `.iso` onto a Ventoy drive or flash in DD/ISO mode with Rufus.
* **VMware / QEMU:** Create a Fedora 64-bit VM (4 GB+ RAM, 3D acceleration enabled) and attach the `.iso`.
* **Install to Disk:** Log in at **Paradox Gate** (`liveuser` / `paradox`), open the **Launcher** (`Super + Space`), and run **Install Paradox OS** (`paradox-installer` / Anaconda WebUI).

---

## The 5 Realms

Switch Realms live across the entire OS—morphing Hyprland window framing, `PxTheme` app geometry, the Radial Command Crown, procedural 1080p wallpapers, adaptive cursors, and synthesized WAV soundscapes:

| Realm | Tagline | Corner Radius | Border | Layout Mode | Crown Form |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Moss** | Organic Sanctuary | `12px` | `1px` | Floating | Circular polar dial |
| **Chronograph** | Watchmaker's Instrument | `4px` | `1px` | Floating | 36-tick horological bezel + vernier needle |
| **Sumi** | Brutalist Manga & Ink | `0px` | `2px` | Tiled | Katana sector fan + vermilion Hanko stamp |
| **Vitreous** | Liquid-Glass Refraction | `16px` | `1px` + specular rim | Floating | Double-rimmed glass astrolabe |
| **Monolith** | Neo-Brutalist Concrete | `2px` | `2px` | Tiled | Stepped rectilinear concrete turret |

---

## Native C++20 / Qt6 Application Suite

| App | Role | Highlights |
| :--- | :--- | :--- |
| **Odin** (`odin`) | Settings & Hardware Hub | 9 modules, `Ctrl+F` search, 5-Realm visual gallery, live Hyprland tuning |
| **Rift** (`rift`) | Dual-Pane File Manager | `F3` Split Dual-Pane (`Tab`, `F5` Copy, `F6` Move), Trash Vault, async archives |
| **Pulse** (`pulse`) | System Monitor | Process tree, CPU/memory telemetry, live open port inspector |
| **Vault** (`vault`) | Disk Utility | `lsblk` partition map, `udisksctl` mount/eject, SMART health, ISO flasher |
| **Aether** (`aether`) | Software Center | Unified Fedora `dnf` + Flathub browser & updater |
| **Scribe** (`scribe`) | Text & Code Editor | Multi-tab editing, line gutter, session restore, live Markdown preview |
| **Prism** (`prism`) | Image Viewer | Filmstrip, zoom/pan, hex eyedropper, Set as Wallpaper |
| **Folio** (`folio`) | PDF Reader | Poppler Qt6 high-DPI rendering, TOC, search, Dark-Mode page invert |
| **Echo** (`echo`) | Media Player | Audio/video playback, folder playlists, speed control, Mini-Player |
| **Paradox Gate** | Boot Greeter | Native `greetd` IPC (`$GREETD_SOCK`), live Realm wallpaper & clock |
| **Shutter** | Capture Engine | Region/full screenshots (`grim`/`slurp`/`swappy`) & Wayland recording (`wf-recorder`) |

---

## Core Keybinds & CLI Tools

* **Shell & Navigation:** `Super + Space` (Launcher), `Alt + W` (Radial Command Crown), `Super + W` (Workspaces), `Super + V` (Clipboard History), `Super + L` (Lockscreen)
* **Apps:** `Super + I` (Odin), `Super + E` (Rift / `F3` Dual-Pane), `Ctrl + Shift + Esc` (Pulse), `Alt + Enter` (Foot Terminal), `Print` / `Super + Shift + S` (Shutter)
* **CLI Tools:**
  * `paradox-realm` (`set <realm> [dark|light]`, `next`, `prev`, `polarity toggle`)
  * `paradox-doctor` (`--fix` end-to-end diagnostics & self-repair)
  * `paradox-sound` (`on`, `off`, `toggle`, `play <tick|open|notify|shift>`)
  * `paradox-fetch` (Realm-aware terminal identity readout)
  * `paradox-winctl`, `paradox-ws`, `paradox-appctl`, `paradox-shutter`, `paradox-installer`

---

## Build From Source & ISO Pipeline

```bash
# 1. Full install on Fedora (dependencies, symlinks, wallgen, 9 native apps, Paradox Gate)
./install.sh

# 2. Rebuild all native apps, 10 wallpapers, and verify with paradox-doctor
./build-all.sh

# 3. Assemble a bootable Live ISO (stages /opt/paradox-os & /etc/skel, runs livemedia-creator --no-virt)
./iso/build-iso.sh
```
