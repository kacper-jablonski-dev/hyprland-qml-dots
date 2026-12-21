# hyprland-qml-dots

My Hyprland + Quickshell desktop, managed with [chezmoi](https://chezmoi.io).

## Install

On a fresh CachyOS / Arch machine (Plasma or another desktop can stay):

```sh
curl -fsSLo /tmp/install.sh https://raw.githubusercontent.com/kacper-jablonski-dev/hyprland-qml-dots/main/install.sh
bash /tmp/install.sh
# works in fish and bash; don't pipe it into bash, it asks questions
```

It installs git + chezmoi, clones this repo, asks whether the machine is a
`desktop` or a `laptop`, installs `packages/common.txt` plus that machine's list
(and `packages/aur.txt` with paru), shows which existing files would change and
backs them up, then applies. Run it again after the package lists change.

Per machine: `hosts/<machine>.lua` (monitors, input), chosen through
`~/.config/hypr/host.lua`, which chezmoi writes from the answer. Not in the repo:
`~/.config/quickshell/private.json` (weather key, city), `~/.config/hypr/settings.lua`
(the Settings window's values) and the generated colour files.

## Keeping machines in sync

```sh
chezmoi update            # before editing: pull + apply what the other machine pushed
# ...edit the real files under ~/.config as usual...
chezmoi re-add            # copy the edits back into the repo
chezmoi git -- add -A && chezmoi git -- commit -m "..." && chezmoi git -- push
```

New files need `chezmoi add <path>` once (re-add only picks up files already tracked).

## Credits

- [surface-dots](https://github.com/snes19xx/surface-dots) by Sandesh Bhandari
  (MIT, see `LICENSES/surface-dots-MIT.txt`): the original Quickshell bar design,
  the theme layout and the workspace pill.
- [quickshell-dots](https://github.com/Juliuszjk/quickshell-dots) by Juliuszjk
  (AGPL-3.0), itself based on surface-dots: `theme.js` and its matugen template,
  `utils/Icons.qml`, `utils/AppGlyphs.js`, `assets/app-icons/app-icons.otf`,
  `services/Hypr.qml`, the bar's workspace pill, the calendar window
  (`calendar/menu`, `calendar/components`, `calendar/editor`,
  `services/CalendarService.qml`, `services/UsosService.qml`, `utils/Dates.qml`,
  `gcal`, `usos-plan`), the parts of the Halogen launcher based on his Spotlight,
  the Settings window's layout and controls (`settings/controls`), the
  wallpaper picker (`wppicker`, `wp-index`), the dashboard's System tab
  (`dashboard/system`, `services/SystemStats.qml`), the dashboard's drawer outline
  (`dashboard/DrawerBackground.qml`), the Weather tab's layout and forecast curve
  (`dashboard/weather`), and the Media tab's lyrics and
  cover (`dashboard/media/LyricList.qml`, `CoverArt.qml`, `services/Lyrics.qml`).
  Each such file says so at the top.
