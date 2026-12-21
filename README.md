<div align="center">

# 🌙 shell-fedora-hyprland

**A minimal Hyprland desktop shell for Fedora, built with Quickshell (QML).<br>
It knows how to disappear, beautifully.**

![Hyprland desktop with the Quickshell quick settings panel open](docs/captures/centre.png)

</div>

## The idea

This is my *omakase* desktop shell: an opinionated, ready-to-use setup where every choice is already made,
so you can stop configuring and start working.

A desktop is about your windows first. The shell stays out of the way: a thin top bar or a tiny pill,
gone in fullscreen, and a dock that only rises when you reach for it. When you need it, it's there,
polished and predictable.

Nothing is reinvented for its own sake: why start from scratch when others already found what works?
The structure and gestures come from **GNOME**, the pill and its pages from **macOS / iOS**,
the clipboard and screenshot tools from **Windows 11**. The rest: opaque panels, gentle animations
and colors pulled from your wallpaper.

## Features

- **A 28 px top bar, or a pill** (right-click the clock) that morphs into a panel: notifications, quick settings, media.
- **Fullscreen mode** (`Super+Z`): nothing left on screen, the bar comes back at the top edge.
- **GNOME-style quick settings**: volume, brightness, Wi-Fi, Bluetooth, power profiles, caffeine…
- **Quiet notifications**: a bubble, then a dot next to the clock.
- **App launcher** (`Super+D`), **clipboard history and emoji picker** (`Super+V`), **screenshot and screen recording** (`Print`).
- **Auto-hiding dock**, **MPRIS media player**, **lock screen**, matching **greetd login screen**.
- Material You colors from the wallpaper (matugen), dark / mixed / light themes, multi-monitor, full keyboard navigation.

<table>
  <tr>
    <td width="50%"><img src="docs/captures/pastille-ouverte.png" alt="Pill mode opened into a quick settings panel"><br><sub>The pill, opened</sub></td>
    <td width="50%"><img src="docs/captures/pleinecran.png" alt="Fullscreen mode with no bar"><br><sub>Fullscreen: just your windows</sub></td>
  </tr>
</table>

More screenshots in [`docs/captures/`](docs/captures/).

## Installation

Fedora with Hyprland 0.55 or newer (Lua config).

```bash
git clone https://github.com/mj42584/shell-fedora-hyprland ~/.config/quickshell/shell-fedora-niri
~/.config/quickshell/shell-fedora-niri/install.sh
```

The script installs the packages, sets up matugen and Papirus, and adds the shell to `~/.config/hypr/hyprland.lua`
(with a backup). It deletes nothing and lists the lines of your old setup (waybar, mako…) to remove.
Then log out and back in. Manual setup: [`docs/hyprland.md`](docs/hyprland.md).

> The folder and config still use the project's old name, `shell-fedora-niri`.

## Hyprland, Niri-style

The shell is meant for Hyprland's **scrolling layout**, like Niri: windows line up side by side
on an endless strip, and you scroll from one to the next instead of watching them shrink.
Workspaces stack **vertically**, always with an empty one at the bottom.

- Three-finger swipe sideways: scroll through the workspace. Up or down: switch workspace.
- Overview (`Super+O` or the top-left hot corner) with the hyprland-scroll-overview plugin.

The config (`layout = "scrolling"`, gestures, vertical animation, plugin) is in [`docs/hyprland.md`](docs/hyprland.md).

## Settings

`~/.config/shell-fedora-niri/config.json`: bar or pill, theme, accent color, wallpaper folder, external commands.
IPC commands: `qs -c shell-fedora-niri ipc show`.

## Learn more

The interface and the docs are in French.

- [`CLAUDE.md`](CLAUDE.md): the full spec.
- [`docs/tests.md`](docs/tests.md): the test checklist.
- [`greeter/`](greeter/): the login screen (greetd).
- [`design/`](design/): the reference mockup.

## License

[MIT](LICENSE). Wallpapers shown in the screenshots and `design/fond-lune.jpg` belong to their authors and are not covered.
