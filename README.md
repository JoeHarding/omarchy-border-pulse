# omarchy-border-pulse

Theme-agnostic animated active window border styles for [Omarchy](https://omarchy.org/) + Hyprland, with a native Quickshell top-bar toggle and style picker (`jwh.border-pulse`).

Colors are derived automatically from the active Omarchy theme's `colors.toml` on every reload (supporting both dark and light themes) with zero background daemons — driven entirely by Hyprland's native GPU `borderangle`, `shadowangle`, and `glowangle` loop animations.

## Styles

- **Neon Pulse** — slow circling single neon comet (`3px`)
- **Neon Halo** — circling neon pulse + soft accent outer glow on the active window
- **Dual Orbit** — twin opposite highlights sweeping around the active window
- **Neon Dual Orbit** — twin opposite highlights + synced orbiting outer & inner neon glow
- **Theme Drift** — slow two-tone blend between the theme's `accent` and a contrasting palette color
- **Neon Theme Drift** — two-tone theme blend + synced orbiting outer & inner glow
- **Rainbow Glow** — slow orbiting 7-stop RGB neon border, outer shadow, and inner glow
- **Static 3px** — bold `3px` theme accent border with no animation (battery-friendly)
- **Off** — restores the theme's default `2px` static border

## Controls

- **Left-click** — toggle on / off (remembers your last chosen style)
- **Right-click** — open the live style picker popup
- **Scroll wheel** — cycle through styles

## Install

1. Add and enable the shell plugin:

```bash
omarchy plugin add https://github.com/JoeHarding/omarchy-border-pulse.git --enable
```

2. Install the companion Hyprland Lua module (`border_pulse.lua`) and wire it into `~/.config/hypr/looknfeel.lua`:

```bash
~/.config/omarchy/plugins/jwh.border-pulse/install-hypr.sh
```

> **Note:** On Hyprland 0.57+, `shadowangle` and `glowangle` register their continuous loop callback when a window is first mapped while enabled. Newly opened windows will loop all glow layers immediately; windows already open prior to installing will pick up the glow loop once reopened.

## License

MIT
