# Noctalia — evaluation notes and adoption guide

Status as of **2026-09-22**: **adopted on branch `noctalia`, confirmed across a
reboot.** Noctalia starts from autostart on all three monitors, owns the
notification bus and the tray, ~96 MB PSS, with none of the old stack running.

On `main` the machine still runs that old stack (waybar + swaync + blueman +
nm-applet + hyprpaper + hyprpolkitagent + hypridle); `git checkout main` reverts
everything.

Read this before changing or reverting any of it — the trial is fully
reproducible from the steps below and the config is reproduced in full, so none
of it needs rediscovering.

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
- **The polkit agent ships disabled** (`[shell] polkit_agent = false`) — same
  trap as the idle behaviors. Nothing warns you; polkit just denies.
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

## What adoption changed (branch `noctalia`)

All of this is on the `noctalia` branch only.

**To revert:**

```sh
cd ~/dotfiles && git checkout main
```

Then either log out and back in (autostart only runs at session start, so a
config reload alone will not bring the old daemons back), or start them by hand:

```sh
pkill -x noctalia
nm-applet & waybar & hyprpaper & hypridle & blueman-applet & swaync &
systemctl --user start hyprpolkitagent
```

Note `git checkout main` removes `.config/noctalia/` from the repo, which leaves
`~/.config/noctalia` a **dangling symlink**. Harmless while noctalia is not
running, and it heals on `git checkout noctalia`. Remove the symlink only if you
are abandoning Noctalia for good.

1. **`.config/hypr/hyprland.lua` autostart** — the seven old daemons replaced by
   `hl.exec_cmd("noctalia --daemon")`. `arch-update --tray` kept. The packages are
   all still installed, so reverting needs no reinstall.
2. **`.config/noctalia/`** added here, with `~/.config/noctalia` symlinked to it
   (`../dotfiles/.config/noctalia`), matching how `.config/hypr` is handled.
   Noctalia reads every `*.toml` in that directory.
3. **Binds re-pointed** at `noctalia msg …` via a `local noct` prefix:

   | Key | Now runs |
   | --- | --- |
   | `SUPER+R` | `panel-toggle launcher` (was rofi; `menu` var kept for scripts) |
   | `SUPER+L` | `session lock` (was hyprlock) — matches the idle lock |
   | `SUPER+N` | `panel-toggle control-center notifications` (was swaync-client) |
   | `SUPER+SHIFT+N` | `notification-dnd-toggle` (was swaync-client -d) |
   | volume / mic / brightness | `volume-*`, `mic-mute`, `brightness-*` (was wpctl / brightnessctl) |
   | media keys | `media toggle|next|previous` (was playerctl) |

   Screenshots stayed on `hyprshot`; `SUPER+E` stayed on nautilus.

4. **Two autostart paths outside this repo had to be suppressed**, or the old
   daemons start on login regardless of `hyprland.lua`:

   - `systemctl --user disable hyprpolkitagent.service` — it was **enabled**, so it
     started independently of autostart and competed with Noctalia's polkit agent.
     **Correction (2026-11-01):** Noctalia's agent is **off by default**
     (`[shell] polkit_agent`), so from 2026-09-22 until 2026-11-01 the session had
     **no polkit agent at all** — every polkit-gated action was silently denied
     (fprintd enroll, KeePassXC Quick Unlock: *"No Polkit authentication agent was
     available"*). Fixed by item 7.
   - `~/.config/autostart/{blueman,nm-applet}.desktop` created with `Hidden=true`,
     shadowing the `/etc/xdg/autostart/` entries. `nm-applet.desktop` only carries
     `NotShowIn=KDE;GNOME`, and Hyprland is neither, so it would otherwise run.

   **Neither is version-controlled** (`~/.config/autostart` is not symlinked into
   this repo), so `git checkout main` does *not* undo them. That is safe: on `main`,
   `hyprland.lua` starts all three explicitly, so hiding the XDG entries and
   disabling the unit changes nothing there. To fully restore the old behaviour:
   `systemctl --user enable hyprpolkitagent.service` and delete the two `.desktop`
   files.

5. **Two more things surfaced only on the first reboot** (2026-09-22), both
   outside this repo and both required for a clean session:

   - **`systemctl --user mask swaync.service`.** swaync ships
     `/usr/share/dbus-1/services/org.erikreider.swaync.service`, which registers it
     as the **D-Bus activation target** for `org.freedesktop.Notifications`. On boot
     something sent a notification before Noctalia was up, D-Bus activated swaync,
     and swaync took the bus name — leaving Noctalia's notification center inert
     while everything looked fine. `disable` does **not** prevent this; activation
     ignores it. Only `mask` does. Verify with:

     ```sh
     busctl --user call org.freedesktop.Notifications /org/freedesktop/Notifications \
       org.freedesktop.Notifications GetServerInformation
     ```

     It must answer `noctalia`. Masking is safe on `main`, where `hyprland.lua` runs
     the swaync binary directly rather than through systemd.

   - **A drop-in making the arch-update tray wait for a tray host**, at
     `~/.config/systemd/user/'app-arch\x2dupdate\x2dtray@autostart.service.d'/wait-for-tray-host.conf`.
     XDG autostart raced Noctalia and the applet died with *"failed to register to
     the StatusNotifierWatcher: the name is not activatable"*. The drop-in polls for
     `org.kde.StatusNotifierWatcher` for up to 30 s, then starts, and always exits 0
     so it can never block login. Any other tray applet added later will need the
     same treatment.

6. **Left in place deliberately**: `hyprlock.conf` and `hypridle.conf` are now
   unused but untouched, because the `session_unlocked` hook standing in for
   `after_sleep_cmd` is still unproven. Do not delete them until it is.

7. **`[shell] polkit_agent = true`** (2026-11-01) in `config.toml` — enables the
   built-in agent that item 4 assumed was running. Applied by a config hot-reload;
   no restart was needed. Confirmed working by a KeePassXC Quick Unlock prompt. With
   `/etc/pam.d/polkit-1` (changelog §15) that prompt accepts a fingerprint.
   Lock-screen fingerprint unlock (`lockscreen.fingerprint`) is **on by default**
   and uses fprintd over D-Bus directly, not PAM. Before fprintd was installed it
   logged `[fingerprint] no fprintd device available` on every lock.

Verified after the change: config parses (`Hyprland --verify-config -c`), 3
monitors up, binds registered, DND toggles and restores, volume round-trips.

## Desktop overrides

The laptop uses the shared monitor rules and Noctalia's built-in polkit
agent. Leave both local override files absent for that setup.

For another machine, adapt `.config/hypr/host.example.lua` to the outputs
shown by `hyprctl monitors` and save it as `.config/hypr/host.lua`. Setting
`workspace_pinning = false` skips both laptop workspace assignments and
the dock reconnect handler. Make sure the file is visible under
`~/.config/hypr/` if Stow links individual files.

Only if a separate authentication agent already starts on login, create
`~/.config/noctalia/zz-local.toml` with the following contents.

```toml
[shell]
polkit_agent = false
```

Check the merged setting with `noctalia config export full | grep polkit_agent`.
Both local files are ignored by Git. Leave the external agent running when
using this override.
