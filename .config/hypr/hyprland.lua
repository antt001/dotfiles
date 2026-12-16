-- Hyprland configuration (Lua)
--
-- Migrated from hyprland.conf (hyprlang) on 2026-09-02. hyprlang has been
-- deprecated in favour of Lua since Hyprland 0.55; the old file is kept as
-- hyprland.conf.legacy for reference.
--
-- Reference config:  /usr/share/hypr/hyprland.lua
-- Every valid option: /usr/share/hypr/stubs/hl.meta.lua
-- Docs:              https://wiki.hypr.land/Configuring/Start/


---------------
---- THEME ----
---------------

-- Swap this line for frappe / latte / macchiato once those are converted too.
local theme = require("themes.catppuccin.mocha")

-- Optional machine-specific settings live in host.lua.  It is deliberately
-- ignored by Git: a clone without that file (such as the laptop) uses only
-- this shared configuration.  If a local file exists, let errors surface so
-- a broken host override is never silently ignored.
local host = {}
local hostOverride = io.open(os.getenv("HOME") .. "/.config/hypr/host.lua", "r")
if hostOverride then
    hostOverride:close()
    host = require("host")
end

for name, value in pairs(host.env or {}) do
    hl.env(name, value)
end

if host.config then
    hl.config(host.config)
end


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- Monitors AND workspace pinning both live in monitors.lua, keyed by EDID
-- description rather than connector name (DP-5/DP-6 became DP-7/DP-8 across a
-- dock re-plug). Supersedes hmonitors.lua / wmonitors.lua, which are kept only
-- for reference.
require("monitors")(host)

if type(host.configure) == "function" then
    host.configure()
end


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "nautilus"
local menu        = "rofi -show drun"   -- kept: still used by scripts / fallback
local noct        = "noctalia msg "     -- IPC prefix for all Noctalia binds


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/
--
-- Noctalia replaces the whole former shell layer: bar (waybar), notifications
-- (swaync), wallpaper (hyprpaper), idle (hypridle), polkit agent, network and
-- Bluetooth applets (nm-applet, blueman-applet) and clipboard history. One
-- process instead of seven. Its own config is ~/.config/noctalia/config.toml,
-- which carries the ported hypridle rules. See ~/dotfiles/NOCTALIA.md.
--
-- --daemon so the command returns once the shell is up rather than blocking.
-- Those packages are still installed; to go back, restore this block from the
-- main branch and stop noctalia.
-- Only Hyprland-specific things belong here. Session-agnostic apps go through
-- XDG autostart (~/.config/autostart), which uwsm runs in a proper systemd
-- scope and which also applies under GNOME/COSMIC. arch-update's tray lives
-- there, in a file arch-update writes itself.
hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia --daemon")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("XDG_PICTURES_DIR", "~/Pictures/Screenshots")

-- uwsm sets these itself from ~/.config/uwsm/env-hyprland. They are kept here
-- so a bare `Hyprland` launch still behaves; harmless duplicates under uwsm.
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 10,

        border_size = 2,

        col = {
            active_border = {
                colors = { theme.rgba("maroon", "ee"), theme.rgba("mauve", "ee") },
                angle  = 45,
            },
            inactive_border = theme.rgba("base", "aa"),
        },

        resize_on_border = false,
        allow_tearing    = false,

        layout = "dwindle",
    },

    decoration = {
        rounding = 5,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = theme.rgba("mantle", "ee"),
        },

        blur = {
            enabled  = true,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("myBezier", { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })

hl.animation({ leaf = "windows",     enabled = true, speed = 7,  bezier = "myBezier" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 7,  bezier = "default", style = "popin 80%" })
hl.animation({ leaf = "border",      enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 8,  bezier = "default" })
hl.animation({ leaf = "fade",        enabled = true, speed = 7,  bezier = "default" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 6,  bezier = "default" })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
    dwindle = {
        preserve_split = true,
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})


----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = -1,
        disable_hyprland_logo   = false,
        -- If the lock app (Noctalia) dies or Hyprland restarts while locked, let a new lock app take the
        -- lock over instead of leaving the dead "lockscreen app died" screen. Added 2026-12-14.
        allow_session_lock_restore = true,
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us,ru,il",
        kb_variant = "",
        kb_model   = "",
        kb_options = "grp:win_space_toggle",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = false,
        },
    },
})

-- Touchpad gestures. The old `gestures { workspace_swipe = false }` block no
-- longer exists; gestures are declared individually and absent means off.
-- hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- The upstream example's placeholder device ("epic-mouse-v1") was carried over
-- from the template config and never matched real hardware. Left here as a
-- template only.
-- hl.device({ name = "epic-mouse-v1", sensitivity = -0.5 })


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

-- See https://wiki.hypr.land/Configuring/Basics/Binds/
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(noct .. "panel-toggle launcher"))
hl.bind(mainMod .. " + U", hl.dsp.window.pseudo())          -- pseudotile focused window
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))    -- dwindle only
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd(noct .. "session lock"))

-- Notifications (Noctalia control center). SUPER+N opens the notifications
-- tab; SUPER+SHIFT+N toggles Do Not Disturb, as swaync-client -d used to.
hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd(noct .. "panel-toggle control-center notifications"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd(noct .. "notification-dnd-toggle"))

-- Screenshots (hyprshot)
hl.bind(mainMod .. " + P",          hl.dsp.exec_cmd("hyprshot -m window"))
hl.bind(mainMod .. " + CTRL + P",   hl.dsp.exec_cmd("hyprshot -m output"))
hl.bind(mainMod .. " + SHIFT + P",  hl.dsp.exec_cmd("hyprshot -m region"))

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
-- Routed through Noctalia so its OSD always reflects the change and volume
-- state stays inside one system. Requires noctalia to be running.
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(noct .. "volume-up"),      { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(noct .. "volume-down"),    { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(noct .. "volume-mute"),    { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(noct .. "mic-mute"),       { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(noct .. "brightness-up"),  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(noct .. "brightness-down"),{ locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd(noct .. "media next"),     { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(noct .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd(noct .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd(noct .. "media previous"), { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
hl.window_rule({
    -- Ignore maximize requests from all apps
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Workspace pinning lives in monitors.lua, next to the monitor rules.
