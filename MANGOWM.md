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
