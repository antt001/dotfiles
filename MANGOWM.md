# MangoWM on CachyOS

This desktop uses MangoWM 0.19.15 with Noctalia 5.8 and Luciole 1.2.
Select **Mango** at login. Hyprland remains available. Sign out first so
the two compositors do not compete for the same user services.

The Mango config lives under `.config/mango`. Link that directory to
`~/.config/mango` if using a separate checkout. Copy `host.example.conf`
to `host.conf` and adapt the connector and scale for this machine.
Noctalia reads the existing config, theme and wallpaper state. Include
`.config/noctalia/zz-mango.toml` alongside its config to guard the
Hyprland unlock hook. Keep only Noctalia's built-in polkit agent enabled.

Super + Q opens Kitty, E opens Luciole, Shift + E with Super opens Nautilus.
Super + R opens the launcher, Super + Shift + R reloads Mango. Super + M
ends the session. Save your work before using it.

Use Super with C to close, V to float, F for fullscreen, J to change split
direction, arrows to focus, 1 through 0 to select tags and Shift with the
same numbers to move windows. Super + S toggles the special workspace and
Super + Shift + S moves a window there. Super + U is unassigned because
Hyprland pseudotiling has no direct equivalent here.

Super + Space cycles US, Russian and Hebrew. Super + L locks, Super + N
opens notifications, Super + Shift + N toggles DND. Super + P captures a
window, Ctrl with it captures the output, Shift selects a region.

Check `mango -p -c ~/.config/mango/config.conf` after editing. In Mango,
check `mmsg get all-monitors`, then test launcher, lock and unlock, display
wake, screen sharing and screenshots. If the session fails, select
Hyprland at the next login. The desktop rule does not set up laptop docks.

## Set up the laptop alongside Hyprland

On CachyOS, keep your existing Hyprland checkout and login entry. Use a
separate directory for this branch. Skip the clone if you already have it.

```sh
sudo pacman -S --needed mangowm noctalia luciole kitty nautilus brightnessctl xdg-desktop-portal-wlr xdg-desktop-portal-gtk
git clone --single-branch --branch mangowm https://github.com/antt001/dotfiles.git ~/dotfiles-mangowm
cd ~/dotfiles-mangowm
mkdir -p ~/.config
ln -sT "$PWD/.config/mango" ~/.config/mango
```

These links intentionally fail if the destination exists. Inspect any existing
config before merging it. Leave `host.conf` absent for the first login.
The example targets the desktop's DP-3 at 150%. In Mango, use
`mmsg get all-monitors` to identify the internal panel and dock outputs
before adding local rules. The Hyprland Lua dock rules do not carry over.

If Noctalia is already set up, keep its config and link just the unlock
hook from the new checkout. If you already have a custom unlock hook,
merge the guard manually so you keep its behavior.

```sh
cd ~/dotfiles-mangowm
ln -sT "$PWD/.config/noctalia/zz-mango.toml" ~/.config/noctalia/zz-mango.toml
```

On a laptop without a Noctalia config, use this link instead of the hook-only link.

```sh
ln -sT ~/dotfiles-mangowm/.config/noctalia ~/.config/noctalia
```

Check the files before logging out.

```sh
mango -p -c ~/.config/mango/config.conf
noctalia config validate
noctalia config export full | grep polkit_agent
systemctl --user is-enabled hyprpolkitagent.service
```

The shared setup expects Noctalia's agent to be true and the standalone
service disabled. If both are enabled, disable the standalone service for
the next login with `systemctl --user disable hyprpolkitagent.service`.
Check the AC adapter name under `/sys/class/power_supply/`. The shared
idle command suspends only when `AC/online` reads 0. A different name
will prevent automatic suspend.

Save your work, sign out and choose **Mango**. In Noctalia select the
built-in Catppuccin theme in dark mode. Theme selection and the active
wallpaper are per-machine settings. To match the desktop wallpaper and
make Luciole the default folder handler for your user, run the following
in the new session.

```sh
noctalia msg wallpaper-set "$HOME/dotfiles-mangowm/Pictures/Wallpapers/25562.jpg"
xdg-mime default dev.noctalia.luciole.desktop inode/directory
xdg-mime query default inode/directory
```

Test the internal display first, then connect and disconnect the dock.
The laptop hardware and resume behavior still need a live test.
