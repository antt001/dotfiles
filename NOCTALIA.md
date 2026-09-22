# Noctalia — evaluation notes and adoption guide

Status as of **2026-09-22**: **evaluated, works, NOT adopted.** Nothing here is
wired into the session yet; a reboot returns the machine to waybar + swaync +
blueman + nm-applet + hyprpaper + hyprpolkitagent + hypridle.

Read this before re-evaluating or adopting — the trial is fully reproducible from
the steps below and the config is reproduced in full, so none of it needs
rediscovering.

## What it is

[noctalia-dev/noctalia](https://github.com/noctalia-dev/noctalia) — a Wayland
desktop shell (bar, launcher, notifications, control center, lock screen,
wallpaper, OSD, clipboard, polkit agent). A *shell*, not a DE: window management
stays with Hyprland.

**Get the version right — the naming is confusing:**

| Package | Ver | What it is |
| --- | --- | --- |
| `extra/noctalia` | 5.1.0 | **The one to use.** C++ / OpenGL ES, no Qt, no GTK. TOML config. |
| `cachyos/noctalia-shell` | 4.7.7 | Old Quickshell/QML generation. Pulls `noctalia-qs`. **Skip.** |
| `cachyos/cachyos-hypr-noctalia` | 1.2.6 | CachyOS opinionated settings. **Not needed — see below.** |

v5 is a ground-up rewrite that dropped Qt (v4 leaked ~300 MB; v5 is roughly a
sixth of that per monitor). Installed: `pacman -S noctalia` — 13.4 MB download,
deps are bare Wayland/C libs.

**Do not install `cachyos-hypr-noctalia`.** It only writes to `/etc/skel` and
`/etc/profile.d/`, so it cannot clobber `~/.config` — but it drags in `dolphin`
(we use nautilus), `gnome-text-editor`, `qview`, `swash`, `kitty`, `ddcutil`,
`nwg-look`, and it `provides`/`conflicts` `cachyos-desktop-settings`. Its only
value is a reference config, and the useful parts are captured here. If you want
to read it anyway: `git clone --depth 1 https://github.com/cachyos/cachyos-hypr-noctalia`.

## What it replaces, and what that saved

Measured PSS (not RSS — RSS double-counts shared libs and overstates this by ~2x):

| Process | PSS |
| --- | ---: |
| `blueman-tray` + `blueman-applet` | 105.4 MB |
| `waybar` | 58.5 MB |
| `swaync` | 55.9 MB |
| `hyprpolkitagent` | 15.9 MB |
| `hyprpaper` | 15.0 MB |
| `nm-applet` | 7.7 MB |
| **total, 7 processes** | **258.5 MB** |
| `noctalia` (3 monitors, all services) | **~112 MB, 1 process** |

Net ~157 MB / 61%. On a 64 GB machine that is not the argument — the argument is
one config file and one process instead of seven daemons in seven formats.

`rofi` is not in the table: it is not resident, it costs only while open. Its
replacement also exposes a dmenu socket at
`/run/user/1000/noctalia-dmenu-wayland-1.sock` for scripts that pipe into `rofi -dmenu`.

Noctalia also absorbs `cliphist` (binds `ext_data_control_manager_v1`) and takes
over hypridle's lock-before-sleep (it holds a logind sleep-delay inhibitor).

## Reproducing the trial (no dotfiles changes, survives nothing)

```sh
pkill -x waybar; pkill -x swaync
pkill -x blueman-tray; pkill -x blueman-applet; pkill -x nm-applet
pkill -x hyprpaper; pkill -x hyprpolkitagent; pkill -x hypridle
nohup noctalia --daemon > /tmp/noctalia.log 2>&1 &
```

Restore: kill noctalia, then restart each of the above. Exact cmdlines:

```
/usr/bin/python /usr/bin/blueman-tray
/usr/bin/python /usr/sbin/blueman-applet
nm-applet
hyprpaper
/usr/lib/hyprpolkitagent/hyprpolkitagent
```

## The config that was tested

Lives at `~/.config/noctalia/config.toml`. Reproduced in full so it survives a
wipe of `~/.config`. It ports `hypridle.conf` — **including the deliberate
battery-only suspend rule**, which Noctalia has no native condition for, so it
goes through `action = "command"`:

```toml
[idle]
behavior_order = ["dim", "lock", "screen-off", "suspend"]
pre_action_fade_seconds = 0          # hypridle had no fade overlay

[idle.behavior.dim]                  # 2.5 min
timeout = 150
action = "command"
command = "brightnessctl -s set 10"
resume_command = "brightnessctl -r"
enabled = true

[idle.behavior.lock]                 # 5 min
timeout = 300
action = "lock"
enabled = true

[idle.behavior.screen-off]           # 5.5 min
timeout = 330
action = "screen_off"
enabled = true

[idle.behavior.suspend]              # 10 min, ONLY on battery
timeout = 600
action = "command"
command = '[ "$(cat /sys/class/power_supply/AC/online)" = 1 ] || systemctl suspend'
enabled = true

[hooks]
# Stand-in for hypridle's after_sleep_cmd. Noctalia has NO after-sleep/resume
# hook; session_unlocked is the nearest fit and lands after resume in practice
# because the session locks before sleeping. UNTESTED as of 2026-09-22.
session_unlocked = "sleep 3 && hyprctl dispatch dpms on"
```

Verify it parsed — the startup log prints the count and each behavior:

```
config] idle behaviors=4
config] hooks kinds with commands=1
idle] registered idle behavior 'dim' timeout=150s ...
```

## Gotchas worth not rediscovering

- **`~/.local/state/noctalia/settings.toml` loads LAST and wins.** The GUI writes
  it. If a hand-written value in `config.toml` seems ignored, look there first.
  Safe to delete to clear GUI overrides.
- **`config-reload` returns `ok` but logs nothing** and did not visibly apply a
  config written after startup began. Restart the process to be sure, and read
  the startup lines above to confirm.
- **Noctalia reads *every* `*.toml`** in `~/.config/noctalia/`, merged
  alphabetically — not just `config.toml`.
- **Per-monitor bar overrides match on connector name OR any substring of the
  monitor description.** This is the important one for this machine: bars can be
  keyed on `P2425HE` or a serial, so the DP-MST connector churn that forced
  `desc:` in `monitors.lua` does not reappear. **But** the OSD and lock-screen
  `monitors = [...]` filters take connector names *only* — leave them empty.
- **Idle behaviors ship `enabled = false`.** Installing Noctalia and stopping
  hypridle without writing the config above leaves nothing dimming, locking or
  suspending.
- Bars spawn on every monitor by default; per-monitor entries are *overrides*.
- Wallpaper is enabled by default and draws its own — stopping hyprpaper does not
  leave a blank screen.

## What was and was not proven

Proven on this machine, 2026-09-22:

- Three monitors incl. eDP-1 at fractional 1.25 — bars on all three.
- Bluetooth (own BlueZ agent), network (own NM secret agent), notifications
  (owns `org.freedesktop.Notifications`), tray, launcher: all working.
- Survived a full dock teardown, a dead-display state, two replugs, a forced
  renderer reload and a VT switch without crashing or losing IPC. See changelog
  §13 Update 2026-09-22 — that failure was **not** Noctalia's and would have
  happened identically under waybar.

Not proven:

- **The `session_unlocked` hook.** Needs a suspend/resume cycle with a healthy dock.
- **Long-run memory.** Drifted 106.9 → 115.6 MB over 32 abnormal minutes. Not the
  v4 leak, but worth a re-check across a normal day.
- Behaviour after a *reboot* — the trial never restarted the session.

## To adopt it (not done)

1. `~/.config/hypr/config/autostart.lua` (or wherever autostart lives):
   `hl.exec_cmd("noctalia")` — or `noctalia --daemon` if the compositor wants the
   command to return.
2. Port binds to `hl.bind` using `noctalia msg …`. The IPC verbs:
   `panel-toggle launcher|control-center|clipboard|wallpaper|session`,
   `settings-toggle`, `window-switcher`, `session lock`,
   `volume-up|volume-down|volume-mute|mic-mute`, `media toggle|next|previous`,
   `brightness-up|brightness-down`, `screenshot-region|screenshot-fullscreen`.
   `KEYBINDINGS.md`'s paste block is still hyprlang and needs translating anyway.
3. Remove waybar / swaync / blueman / nm-applet / hyprpaper / hyprpolkitagent /
   hypridle from autostart. Keep the packages installed until you are sure.
4. Move `config.toml` into `~/dotfiles/.config/noctalia/` and symlink, matching
   how `.config/hypr` is handled.
5. hyprlock and hypridle configs become dead weight — leave them in place until
   the hook above is proven.
