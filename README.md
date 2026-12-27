<div align="center">

# shell-fedora-hyprland

**A minimal Hyprland desktop shell for Fedora, built with Quickshell (QML).<br>
It knows how to disappear, beautifully.**

https://github.com/user-attachments/assets/e8203f8c-aa97-4cd7-a83f-d8668cd39205

</div>

## The idea

This is my *omakase* desktop shell: an opinionated, ready-to-use setup where every choice is already made,
so you can stop configuring and start working.

A desktop is about your windows first. The shell stays out of the way: a tiny pill at the top,
gone in fullscreen, and a dock that only rises when you reach for it. When you need it, it's there,
polished and predictable.

Nothing is reinvented for its own sake: why start from scratch when others already found what works?
The structure and gestures come from **GNOME**, the pill and its pages from **macOS / iOS**,
the clipboard and screenshot tools from **Windows 11**. The rest: opaque panels, gentle animations
and colors pulled from your wallpaper.

## Features

- **A pill** with the time, that morphs into a panel: notifications, quick settings, media.
- **Fullscreen mode** (`Super+Z`, or right-click the pill): nothing left on screen, the pill comes back at the top edge.
- **GNOME-style quick settings**: volume, brightness, Wi-Fi, Bluetooth, power profiles, caffeine…
- **Quiet notifications**: a bubble you can always close, then a dot next to the clock.
- **App launcher** (`Super+D`) with an app grid: docked, most used, then everything by category.
- **Task switcher** (`Alt+Tab`): apps in most recent order, with their windows below, like GNOME.
- **Clipboard history and emoji picker** (`Super+V`), **screenshot and screen recording** (`Print`).
- **Auto-hiding dock**, **MPRIS media player**, **lock screen**, matching **greetd login screen**.
- **Shell settings**: one window for the wallpaper, colors, pill, dock, launcher, notifications, lock, login screen, language and updates.
- **Built to stay up**: the shell restarts after a crash, and a fallback screen lock takes over if it can't.
- **Update assistant**: locks Hyprland, Quickshell, matugen and Papirus in dnf, updates them one by one, tests the shell and rolls back what breaks it.
- Material You colors from the wallpaper (matugen), dark / mixed / light themes, multi-monitor, full keyboard navigation.

## Installation

Fedora with Hyprland 0.55 or newer (Lua config) and Quickshell 0.3 or newer.
If Hyprland is missing, the script installs it with kitty from a third-party COPR, `lionheartp/Hyprland`, after asking you.

```bash
git clone https://github.com/mj42584/shell-fedora-hyprland ~/.config/quickshell/shell-fedora-hyprland
~/.config/quickshell/shell-fedora-hyprland/install.sh
```

The script installs the packages, sets up matugen and Papirus, and adds the shell, its startup and its shortcuts
to `~/.config/hypr/hyprland.lua` (with a backup). Shortcuts already set on the same keys are replaced.
Without any Hyprland config yet, it first copies [`hyprland/hyprland.lua`](hyprland/hyprland.lua): scrolling columns, Niri-like shortcuts, US keyboard (change it in the shell settings, Language). An existing config is never replaced.
It also installs what a bare Fedora lacks: Wi-Fi and Bluetooth support, sound, kitty, a file manager if there is none, and the network, Bluetooth and sound settings apps.
It sets up the login screen too, unless you already have one (GDM, SDDM…): then run `greeter/installer.sh` to switch.
It deletes nothing and lists the lines of your old setup (waybar, mako…) to remove.
From a text console, it then offers to start Hyprland with the shell; from another desktop, log out and pick Hyprland. Manual setup: [`docs/hyprland.md`](docs/hyprland.md).

> The folder and config still use the project's old name, `shell-fedora-hyprland`.

## Hyprland, Niri-style

The shell is meant for Hyprland's **scrolling layout**, like Niri: windows line up side by side
on an endless strip, and you scroll from one to the next instead of watching them shrink.
Workspaces stack **vertically**, always with an empty one at the bottom.

- Three-finger swipe sideways: scroll through the workspace. Up or down: switch workspace (or `Super+↑` / `Super+↓`).
- Overview (`Super+O` or the top-left hot corner) with the hyprland-scroll-overview plugin, built by the install script and rebuilt when Hyprland changes.

The config (`layout = "scrolling"`, gestures, vertical animation, plugin) is in [`docs/hyprland.md`](docs/hyprland.md).

## Settings

`~/.config/shell-fedora-hyprland/config.json`: theme, accent color, wallpaper folder, external commands.
IPC commands: `qs -c shell-fedora-hyprland ipc show`.

## Languages

French and English. The shell follows the system language, or pick one in Shell settings › Language.
To add yours: `python3 outils/traduire.py de` creates `traductions/de.json` (French text → your text; `en.json` shows the English).
Fill it in, choose it in the settings, and the shell updates each time you save. Texts left empty show in English.

## Learn more

The docs are in French.

- [`CLAUDE.md`](CLAUDE.md): the full spec.
- [`docs/tests.md`](docs/tests.md): the test checklist.
- [`greeter/`](greeter/): the login screen (greetd).

## License

[MIT](LICENSE). Wallpapers shown in the demo and `design/fond-lune.jpg` belong to their authors and are not covered.
